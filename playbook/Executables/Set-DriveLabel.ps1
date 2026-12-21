<#
  Domain OS - names the Windows drive (normally C:) "Domain OS" in Explorer (since 2.4.3).

  What: the volume label of the system drive (%SystemDrive%) is set to "Domain OS" through Win32_Volume. Only the
  label changes: no file, no partition, no drive letter. The label it had before is saved first (once, the first
  original wins) to %ProgramData%\Domain OS\Undo\drivelabel.json; "Undo Domain OS" (or -Restore) puts it back.
  The saved file is used only when Domain OS wrote it (owner SYSTEM / Administrators / TrustedInstaller).

  Exit code: 0 = done, nothing to do, or a failed rename (logged; a label is cosmetic and never stops the install);
             -Restore: 0 = put back or nothing saved, 1 = it could not be put back (the saved label is kept).
  Log: %ProgramData%\Domain OS\Logs\install.log
#>
[CmdletBinding()]
param([switch]$Restore)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'DomainOS-Common.ps1')
if (Start-DomainOSElevated $MyInvocation.MyCommand.Path $PSBoundParameters) { exit 0 }
$data = $DomainOSData
$saved = Join-Path $data 'Undo\drivelabel.json'
$log = Join-Path $data 'Logs\install.log'
$want = 'Domain OS'
function Write-Log([string]$text) { try { Add-Content -Path $log -Value ('{0:yyyy-MM-dd HH:mm:ss}  [DriveLabel] {1}' -f (Get-Date), $text) -Encoding UTF8 } catch { }; Write-Host $text }

function Get-SystemVolume {
    $letter = $env:SystemDrive.TrimEnd('\')            # "C:"
    $v = Get-CimInstance Win32_Volume -Filter ("DriveLetter='{0}'" -f $letter) | Select-Object -First 1
    if (-not $v) { throw "the volume of $letter was not found" }
    return $v
}

function Set-Label($vol, [string]$label) {
    Set-CimInstance -InputObject $vol -Property @{ Label = $label } | Out-Null
    $now = [string](Get-SystemVolume).Label
    if ($now -ne $label) { throw "the label is '$now' after writing '$label'" }
}

try {
    Protect-DomainOSData
    New-Item -ItemType Directory -Force -Path (Join-Path $data 'Logs'), (Join-Path $data 'Undo') | Out-Null
    if ($Restore) {
        if (-not (Test-Path $saved)) { exit 0 }
        if (-not (Test-DomainOSFile $saved)) { throw "$saved was not written by Domain OS: not used" }
        $s = Get-Content -Path $saved -Raw -Encoding UTF8 | ConvertFrom-Json
        $vol = Get-SystemVolume
        if ($s.drive -ne $vol.DriveLetter) { throw "$saved is for drive $($s.drive), the system drive is $($vol.DriveLetter): not used" }
        $old = [string]$s.label
        if ($old.Length -gt 32) { throw "$saved holds a label longer than NTFS allows: not used" }
        Set-Label $vol $old
        Remove-Item -Force $saved
        Write-Log ("Drive {0} label put back to '{1}'" -f $vol.DriveLetter, $old)
        exit 0
    }
    try {
        $vol = Get-SystemVolume
        $cur = [string]$vol.Label
        if ($cur -eq $want) { Write-Log "Drive $($vol.DriveLetter) is already named '$want'"; exit 0 }
        if (-not (Test-Path $saved)) {
            $json = @{ drive = $vol.DriveLetter; label = $cur } | ConvertTo-Json -Compress
            [System.IO.File]::WriteAllText($saved, $json, (New-Object System.Text.UTF8Encoding($false)))
        }
        Set-Label $vol $want
        Write-Log ("Drive {0} label '{1}' -> '{2}'" -f $vol.DriveLetter, $cur, $want)
    } catch {
        Write-Log "FAILED to name the drive (nothing else depends on it): $($_.Exception.Message)"
    }
    exit 0
} catch {
    Write-Log "FAILED: $($_.Exception.Message)"
    exit 1
}
