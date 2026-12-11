<#
  Domain OS - the parts of the Domain OS look that belong to the whole PC (since 2.5.8, options theme-dark / theme-light;
  the colours are in interface.yml, the wallpapers and the per-account themes in Set-Wallpapers.ps1). The same in both
  themes:
    1. Start > Domain OS > "Dark theme" / "Light theme": shortcuts to Program Files\Domain OS\Themes\Domain OS Dark.theme /
       Domain OS Light.theme. Opening a .theme file is how Windows applies a theme (ShellExecute on the file, see the
       Theme File Format page on learn.microsoft.com): the look switches without a reinstall. Only for a theme whose
       pictures are on the PC.
    2. The system drive icon in Explorer: HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\DriveIcons\<letter>\
       DefaultIcon = Appearance\drive.ico (Microsoft's documented way: "Assign a Custom Icon and Label to a Drive
       Letter"). Only when no other program set an icon for that drive. The drive label "Domain OS" is Set-DriveLabel.ps1.
    3. The icon of the Domain OS folder in the Start menu: desktop.ini (IconResource) in the folder and the folder's
       read-only attribute, the documented way to give a folder its own icon. Explorer shows it; Start may keep its own
       folder icon in the All list on some builds.
    4. Settings > System > About, support entry: HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\OEMInformation
       Manufacturer = Domain OS, SupportURL = https://6kane1.github.io/DomainOS/, Logo = Appearance\oem-logo.bmp
       (120 x 120, 24-bit). ONLY when the PC maker left that key empty (no Manufacturer, Model, SupportURL, SupportPhone,
       SupportHours or Logo): on a laptop or a ready-made PC the maker's entry stays. Display only: firmware, WMI and
       drivers still see the real hardware.
  What each part found before is saved first (once, the first original wins) to %ProgramData%\Domain OS\Undo\
  appearance.json; the file is used only when Domain OS wrote it (owner SYSTEM / Administrators / TrustedInstaller).
  -Restore ("Undo Domain OS") puts back exactly that: a value is put back or deleted only while it still holds what
  Domain OS wrote (a value the user or a program changed since is left alone), keys Domain OS created are deleted when
  they are empty again, the shortcuts, the theme copies and desktop.ini go.

  Exit code: install 0 = done or a part skipped / failed (logged: the look is cosmetic and never stops the install),
             1 = the data folder could not be prepared (nothing changed); -Restore 0 = put back or nothing saved,
             1 = something could not be put back (the saved file is kept for the next Undo).
  Log: %ProgramData%\Domain OS\Logs\install.log
#>
[CmdletBinding()]
param([switch]$Restore)

$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
. (Join-Path $here 'DomainOS-Common.ps1')
if (Start-DomainOSElevated $MyInvocation.MyCommand.Path $PSBoundParameters) { exit 0 }
$data = $DomainOSData
$saved = Join-Path $data 'Undo\appearance.json'
$log = Join-Path $data 'Logs\install.log'
$app = Join-Path $env:ProgramFiles 'Domain OS'
$assets = Join-Path $app 'Appearance'
$themesOut = Join-Path $app 'Themes'
$menu = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Domain OS'
$oemKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\OEMInformation'
$oemFields = @('Manufacturer', 'Model', 'SupportURL', 'SupportPhone', 'SupportHours', 'Logo')
$letter = $env:SystemDrive.TrimEnd('\').TrimEnd(':')
$iconsKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\DriveIcons'
$driveKey = Join-Path $iconsKey $letter
$want = [ordered]@{
    Manufacturer = 'Domain OS'
    SupportURL   = 'https://6kane1.github.io/DomainOS/'
    Logo         = (Join-Path $assets 'oem-logo.bmp')
}
$driveIcon = Join-Path $assets 'drive.ico'
$folderIcon = Join-Path $assets 'folder.ico'
$shortcuts = [ordered]@{ Dark = 'Dark theme'; Light = 'Light theme' }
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
function Save-AppearanceState($s) {
    $tmp = $saved + '.tmp'
    $s | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $tmp -Encoding UTF8
    Move-Item -LiteralPath $tmp -Destination $saved -Force
}

try {
    Protect-DomainOSData
    New-Item -ItemType Directory -Force -Path (Join-Path $data 'Logs'), (Join-Path $data 'Undo') | Out-Null
} catch { Write-Log "FAILED: the Domain OS data folder could not be prepared ($($_.Exception.Message)): nothing changed"; exit 1 }

$state = $null
if (Test-Path -LiteralPath $saved) {
    if (-not (Test-DomainOSFile $saved)) { Write-Log "$saved was not written by Domain OS: not used"; if ($Restore) { exit 1 } else { exit 0 } }
    try { $state = Get-Content -LiteralPath $saved -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop } catch { $state = $null }
    if (-not $state) { Write-Log "$saved cannot be read: nothing is changed or put back"; if ($Restore) { exit 1 } else { exit 0 } }
}

# ======================================== Undo ======================================================================
if ($Restore) {
    $bad = 0
    # 1. shortcuts and the theme copies (the Start folder and Program Files\Domain OS go after a complete Undo anyway)
    foreach ($n in $shortcuts.Values) { Remove-Item -LiteralPath (Join-Path $menu "$n.lnk") -Force -ErrorAction SilentlyContinue }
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
    } catch { $bad++; Write-Log "FAILED drive icon: $($_.Exception.Message)" }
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
    } catch { $bad++; Write-Log "FAILED Start folder icon: $($_.Exception.Message)" }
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
    } catch { $bad++; Write-Log "FAILED OEM support entry: $($_.Exception.Message)" }
    Update-ShellIcons
    if ($bad -gt 0) { Write-Log 'Something of the look was not put back: appearance.json is kept for the next Undo'; exit 1 }
    Rename-Item -LiteralPath $saved -NewName ('appearance-restored-{0:yyyyMMdd-HHmmss}.json' -f (Get-Date)) -ErrorAction SilentlyContinue
    exit 0
}

# ======================================== Install ===================================================================
if (-not $state) { $state = [pscustomobject]@{ saved = (Get-Date).ToString('o') } }
function Set-Part([string]$name, $value) {
    if ($state.PSObject.Properties.Name -contains $name) { $state.$name = $value } else { $state | Add-Member -NotePropertyName $name -NotePropertyValue $value }
}

# 0. the files: icons and the logo into Program Files\Domain OS\Appearance
$haveAssets = $false
try {
    New-Item -ItemType Directory -Force -Path $assets | Out-Null
    foreach ($n in 'drive.ico', 'folder.ico', 'oem-logo.bmp') { Copy-Item -LiteralPath (Join-Path $here "Appearance\$n") -Destination $assets -Force }
    $haveAssets = $true
} catch { Write-Log "The icons could not be copied ($($_.Exception.Message)): drive icon, folder icon and the About logo are skipped" }

# 1. the themes in Start > Domain OS
try {
    New-Item -ItemType Directory -Force -Path $themesOut, $menu | Out-Null
    $shell = New-Object -ComObject WScript.Shell
    foreach ($look in $shortcuts.Keys) {
        $folder = Get-DomainOSWallpaperDir $look
        $first = @(Get-ChildItem -LiteralPath $folder -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.jpg', '.jpeg', '.png' } | Sort-Object Name)[0]
        $file = Join-Path $themesOut "Domain OS $look.theme"
        $lnk = Join-Path $menu "$($shortcuts[$look]).lnk"
        if (-not $first) { Remove-Item -LiteralPath $file, $lnk -Force -ErrorAction SilentlyContinue; Write-Log "Theme Domain OS ${look}: its pictures are not on this PC, not offered"; continue }
        Get-DomainOSThemeText $look $folder $first.FullName | Set-Content -LiteralPath $file -Encoding Unicode
        $link = $shell.CreateShortcut($lnk)
        $link.TargetPath = $file
        $link.Description = "Switch Windows to the Domain OS $look look (wallpapers, accent colour, $($look.ToLower()) mode)"
        $link.Save()
        Write-Log "Start > Domain OS > $($shortcuts[$look]): $file"
    }
} catch { Write-Log "The theme shortcuts could not be made ($($_.Exception.Message)); the themes stay in Settings > Personalization > Themes" }

# 2. drive icon
if ($haveAssets) {
    try {
        $cur = Get-Value (Join-Path $driveKey 'DefaultIcon') ''
        $mine = $state.drive -and $state.drive.written -and $cur.data -eq [string]$state.drive.icon
        if ((Test-Path -LiteralPath $driveKey) -and -not $mine -and -not ($state.drive -and $state.drive.written -and -not $cur.exists)) {
            Write-Log "Drive ${letter}: another program set its icon (DriveIcons\$letter): left as it is"
        } else {
            if (-not ($state.drive -and $state.drive.written)) {
                Set-Part 'drive' ([ordered]@{ written = $true; letter = $letter; icon = $driveIcon; parentExisted = [bool](Test-Path -LiteralPath $iconsKey); keyExisted = [bool](Test-Path -LiteralPath $driveKey) })
                Save-AppearanceState $state
            }
            New-Item -Path (Join-Path $driveKey 'DefaultIcon') -Force | Out-Null
            Set-ItemProperty -LiteralPath (Join-Path $driveKey 'DefaultIcon') -Name '(default)' -Value $driveIcon
            Write-Log "Drive ${letter}: Domain OS icon ($driveIcon)"
        }
    } catch { Write-Log "Drive icon not set ($($_.Exception.Message)); nothing else depends on it" }
}

# 3. Start folder icon
if ($haveAssets) {
    try {
        $ini = Join-Path $menu 'desktop.ini'
        $iniOurs = (Test-Path -LiteralPath $ini) -and ((Get-Content -LiteralPath $ini -Raw -ErrorAction SilentlyContinue) -like "*$folderIcon*")
        if ((Test-Path -LiteralPath $ini) -and -not $iniOurs) { Write-Log 'Start folder Domain OS: it has a desktop.ini Domain OS did not write: left as it is' }
        else {
            if (-not ($state.folder -and $state.folder.written)) {
                $ro = [bool]((Get-Item -LiteralPath $menu -Force).Attributes -band [IO.FileAttributes]::ReadOnly)
                Set-Part 'folder' ([ordered]@{ written = $true; readOnlyBefore = $ro })
                Save-AppearanceState $state
            }
            if ($iniOurs) { (Get-Item -LiteralPath $ini -Force).Attributes = 'Normal' }
            "[.ShellClassInfo]`r`nIconResource=$folderIcon,0`r`n" | Set-Content -LiteralPath $ini -Encoding Unicode
            (Get-Item -LiteralPath $ini -Force).Attributes = 'Hidden, System'
            $it = Get-Item -LiteralPath $menu -Force
            $it.Attributes = $it.Attributes -bor [IO.FileAttributes]::ReadOnly
            Write-Log 'Start folder Domain OS: Domain OS icon (desktop.ini)'
        }
    } catch { Write-Log "Start folder icon not set ($($_.Exception.Message)); nothing else depends on it" }
}

# 4. OEM support entry, only when the maker left it empty (or Domain OS wrote it on an earlier install)
try {
    $now = @{}
    foreach ($n in $oemFields) { $now[$n] = Get-Value $oemKey $n }
    $empty = -not @($oemFields | Where-Object { $now[$_].exists -and $now[$_].data.Trim() }).Count
    $ours = $state.oem -and $state.oem.written -and $now['Manufacturer'].data -eq $want['Manufacturer']
    if (-not $haveAssets) { Write-Log 'Settings > About: skipped (the logo is missing)' }
    elseif (-not ($empty -or $ours)) {
        Write-Log 'Settings > About: the PC maker filled the support entry (OEMInformation): left as it is'
        if (-not $state.oem) { Set-Part 'oem' ([ordered]@{ written = $false }); Save-AppearanceState $state }
    } else {
        if (-not ($state.oem -and $state.oem.written)) {
            $before = [ordered]@{}
            foreach ($n in $want.Keys) { $before[$n] = $now[$n] }
            Set-Part 'oem' ([ordered]@{ written = $true; keyExisted = [bool](Test-Path -LiteralPath $oemKey); logo = $want['Logo']; before = $before })
            Save-AppearanceState $state
        }
        if (-not (Test-Path -LiteralPath $oemKey)) { New-Item -Path $oemKey -Force | Out-Null }
        foreach ($n in $want.Keys) { Set-ItemProperty -LiteralPath $oemKey -Name $n -Value $want[$n] -Type String }
        Write-Log "Settings > About: support entry Domain OS ($($want['SupportURL']))"
    }
} catch { Write-Log "Settings > About support entry not set ($($_.Exception.Message)); nothing else depends on it" }

Update-ShellIcons
exit 0
