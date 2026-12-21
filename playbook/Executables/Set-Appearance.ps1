<#
  Domain OS - takes back the parts of the 2.5.8 look that belong to the whole PC (restore only, since 2.5.11). 2.5.8 (a test
  build with a choice of looks) set the icon of the system drive, the icon of the Domain OS folder in the Start menu, the
  support entry in Settings > System > About (only where the PC maker had left it empty) and two theme shortcuts, and
  saved what was there before to %ProgramData%\Domain OS\Undo\appearance.json. No later version sets any of it.

      Set-Appearance.ps1 -Restore    run by Restore-Defaults.ps1 on an update and by Undo Domain OS

  A value is put back or deleted only while it still holds what Domain OS wrote (one the user or a program changed since is
  left alone); keys Domain OS created are deleted when they are empty again. appearance.json is used only when Domain
  OS wrote it (owner SYSTEM / Administrators / TrustedInstaller).
  Exit code: 0 = put back or nothing saved; 1 = something could not be put back (the saved file is kept).
  Log: %ProgramData%\Domain OS\Logs\install.log
#>
[CmdletBinding()]
param([switch]$Restore)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'DomainOS-Common.ps1')
if (-not $Restore) { Write-Host 'Set-Appearance.ps1 only takes the look of 2.5.8 back: run it with -Restore'; exit 1 }
if (Start-DomainOSElevated $MyInvocation.MyCommand.Path $PSBoundParameters) { exit 0 }
$data = $DomainOSData
$saved = Join-Path $data 'Undo\appearance.json'
$log = Join-Path $data 'Logs\install.log'
$app = Join-Path $env:ProgramFiles 'Domain OS'
$assets = Join-Path $app 'Appearance'
$themesOut = Join-Path $app 'Themes'
$menu = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Domain OS'
$oemKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\OEMInformation'
$iconsKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\DriveIcons'
# what 2.5.8 wrote (the logo's path is in the saved file)
$want = [ordered]@{ Manufacturer = 'Domain OS'; SupportURL = 'https://6kane1.github.io/DomainOS/'; Logo = '' }
$folderIcon = Join-Path $assets 'folder.ico'
function Write-Log([string]$text) { try { Add-Content -Path $log -Value ('{0:yyyy-MM-dd HH:mm:ss}  [Appearance] {1}' -f (Get-Date), $text) -Encoding UTF8 } catch { }; Write-Host $text }

# A value of a key: @{ exists; data } (REG_SZ / REG_EXPAND_SZ as written, not expanded).
function Get-Value([string]$key, [string]$name) {
    $item = Get-Item -LiteralPath $key -ErrorAction SilentlyContinue
    if (-not $item -or -not ($item.GetValueNames() -contains $name)) { return [ordered]@{ exists = $false; data = $null } }
    return [ordered]@{ exists = $true; data = [string]$item.GetValue($name, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) }
}
function Test-KeyEmpty([string]$key) {
    $item = Get-Item -LiteralPath $key -ErrorAction SilentlyContinue
    if (-not $item) { return $false }
    return ($item.SubKeyCount -eq 0 -and $item.ValueCount -eq 0)
}
# Explorer reads icons again (documented SHChangeNotify(SHCNE_ASSOCCHANGED)); the drive icon may also need F5.
function Update-ShellIcons {
    try {
        Add-Type -Namespace DomainOS -Name Shell -MemberDefinition '[DllImport("shell32.dll")] public static extern void SHChangeNotify(int e, uint f, IntPtr a, IntPtr b);' -ErrorAction Stop
        [DomainOS.Shell]::SHChangeNotify(0x08000000, 0, [IntPtr]::Zero, [IntPtr]::Zero)
    } catch { Write-Log "Explorer was not told to read the icons again ($($_.Exception.Message)): they show after the next sign-in" }
}

try {
    Protect-DomainOSData
    New-Item -ItemType Directory -Force -Path (Join-Path $data 'Logs'), (Join-Path $data 'Undo') | Out-Null
} catch { Write-Log "FAILED: the Domain OS data folder could not be prepared ($($_.Exception.Message)): nothing changed"; exit 1 }

$state = $null
if (Test-Path -LiteralPath $saved) {
    if (-not (Test-DomainOSFile $saved)) { Write-Log "$saved was not written by Domain OS: not used"; exit 1 }
    try { $state = Get-Content -LiteralPath $saved -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop } catch { $state = $null }
    if (-not $state) { Write-Log "$saved cannot be read: nothing is put back"; exit 1 }
}

$bad = 0
# 1. shortcuts and the theme copies (the Start folder and Program Files\Domain OS go after a complete Undo anyway)
foreach ($n in 'Dark theme', 'Light theme') { Remove-Item -LiteralPath (Join-Path $menu "$n.lnk") -Force -ErrorAction SilentlyContinue }
if (Test-Path -LiteralPath $themesOut) {
    try { Remove-Item -LiteralPath $themesOut -Recurse -Force -ErrorAction Stop } catch { Write-Log "The theme copies could not be deleted now ($($_.Exception.Message)); they go with Program Files\Domain OS" }
}
if (-not $state) { Write-Log 'Nothing else saved for the look of the PC'; exit 0 }
# 2. drive icon
try {
    $d = $state.drive
    if ($d -and $d.written) {
        $k = Join-Path $iconsKey ([string]$d.letter)
        $cur = Get-Value (Join-Path $k 'DefaultIcon') ''
        if ($cur.exists -and $cur.data -eq [string]$d.icon) {
            Remove-Item -LiteralPath (Join-Path $k 'DefaultIcon') -Recurse -Force
            if (-not $d.keyExisted -and (Test-KeyEmpty $k)) { Remove-Item -LiteralPath $k -Force }
            if (-not $d.parentExisted -and (Test-KeyEmpty $iconsKey)) { Remove-Item -LiteralPath $iconsKey -Force }
            Write-Log "Drive $($d.letter): the Windows drive icon is back"
        } elseif ($cur.exists) { Write-Log "Drive $($d.letter): the icon was changed since ($($cur.data)): left as it is" }
    }
} catch { $bad++; Write-Log "NOT PUT BACK: drive icon: $($_.Exception.Message)" }
# 3. Start folder icon
try {
    $f = $state.folder
    if ($f -and $f.written) {
        $ini = Join-Path $menu 'desktop.ini'
        if ((Test-Path -LiteralPath $ini) -and ((Get-Content -LiteralPath $ini -Raw -ErrorAction SilentlyContinue) -like "*$folderIcon*")) {
            (Get-Item -LiteralPath $ini -Force).Attributes = 'Normal'
            Remove-Item -LiteralPath $ini -Force
        }
        if ((Test-Path -LiteralPath $menu) -and -not $f.readOnlyBefore) {
            $it = Get-Item -LiteralPath $menu -Force
            $it.Attributes = $it.Attributes -band (-bnot [IO.FileAttributes]::ReadOnly)
        }
        Write-Log 'Start folder Domain OS: its own icon removed'
    }
} catch { $bad++; Write-Log "NOT PUT BACK: Start folder icon: $($_.Exception.Message)" }
# 4. OEM support entry: each value back only while it still holds what Domain OS wrote
try {
    $o = $state.oem
    if ($o -and $o.written) {
        foreach ($n in $want.Keys) {
            $before = $o.before.$n
            $cur = Get-Value $oemKey $n
            $wrote = if ($n -eq 'Logo') { [string]$o.logo } else { $want[$n] }
            if (-not $cur.exists -or $cur.data -ne $wrote) { if ($cur.exists) { Write-Log "OEMInformation\${n}: changed since, left as it is" }; continue }
            if ($before -and $before.exists) { Set-ItemProperty -LiteralPath $oemKey -Name $n -Value ([string]$before.data) -Type String }
            else { Remove-ItemProperty -LiteralPath $oemKey -Name $n -Force }
        }
        if (-not $o.keyExisted -and (Test-KeyEmpty $oemKey)) { Remove-Item -LiteralPath $oemKey -Force }
        Write-Log 'Settings > About: the Domain OS support entry is removed (as before Domain OS)'
    }
} catch { $bad++; Write-Log "NOT PUT BACK: OEM support entry: $($_.Exception.Message)" }
Update-ShellIcons
# Nothing points to the copied icons any more.
if ($bad -eq 0) { Remove-Item -LiteralPath $assets -Recurse -Force -ErrorAction SilentlyContinue }
if ($bad -gt 0) { Write-Log 'Something of the look was not put back: appearance.json is kept for the next Undo'; exit 1 }
Rename-Item -LiteralPath $saved -NewName ('appearance-restored-{0:yyyyMMdd-HHmmss}.json' -f (Get-Date)) -ErrorAction SilentlyContinue
exit 0
