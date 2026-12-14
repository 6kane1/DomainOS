<#
  Domain OS - devices stay powered while the PC is in use (since 2.4.6).

  What: every device that offers "Allow the computer to turn off this device to save power" (Device Manager, Power
  Management tab; WMI root\wmi MSPower_DeviceEnable) gets it switched off, so the network card, USB hubs and input
  devices are not put into a low-power state between uses. The power plan's USB selective suspend setting does not
  cover these. Recommended by valleyofdoom/PC-Tuning (section 11.37) and Calypto's latency guide; the expected effect is
  fewer wake-up delays on idle devices, measured as DPC/ISR tails and mouse polling jitter.
  The devices it switches are saved first to %ProgramData%\Domain OS\Undo\devicepower.json; a later install adds the devices
  that are new since (until 2.5.10 only the first list was kept, so Undo missed those). "Undo Domain OS" (or -Restore)
  switches exactly the saved ones back on. A device plugged into another port later is a new device to Windows and
  keeps Windows' default until the next install.

  Exit code: 0 = done or nothing to do (a device that refuses is logged, never stops the install);
             -Restore: 0 = put back or nothing saved, 1 = not every saved device could be put back (the list is kept).
  Log: %ProgramData%\Domain OS\Logs\install.log
#>
[CmdletBinding()]
param([switch]$Restore)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'DomainOS-Common.ps1')
if (Start-DomainOSElevated $MyInvocation.MyCommand.Path $PSBoundParameters) { exit 0 }
$data = $DomainOSData
$saved = Join-Path $data 'Undo\devicepower.json'
$log = Join-Path $data 'Logs\install.log'
function Write-Log([string]$text) { try { Add-Content -Path $log -Value ('{0:yyyy-MM-dd HH:mm:ss}  [DevicePower] {1}' -f (Get-Date), $text) -Encoding UTF8 } catch { }; Write-Host $text }

try {
    Protect-DomainOSData
    New-Item -ItemType Directory -Force -Path (Join-Path $data 'Logs'), (Join-Path $data 'Undo') | Out-Null
    $all = @(Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction SilentlyContinue)
    if ($Restore) {
        if (-not (Test-Path $saved)) { exit 0 }
        if (-not (Test-DomainOSFile $saved)) { throw "$saved was not written by Domain OS: not used" }
        $names = @((Get-Content -Path $saved -Raw -Encoding UTF8 | ConvertFrom-Json).devices)
        $bad = 0
        foreach ($n in $names) {
            $d = $all | Where-Object { $_.InstanceName -eq $n } | Select-Object -First 1
            if (-not $d) { continue }                       # the device is gone: nothing to put back
            try { Set-CimInstance -InputObject $d -Property @{ Enable = $true } | Out-Null } catch { $bad++; Write-Log "FAILED to put back power saving of $n : $($_.Exception.Message)" }
        }
        if ($bad -gt 0) { throw "$bad devices could not be put back; the list is kept" }
        Remove-Item -Force $saved
        Write-Log "Power saving put back on $($names.Count) devices"
        exit 0
    }
    $on = @($all | Where-Object { $_.Enable })
    if ($on.Count -eq 0) { Write-Log 'No device has power saving on: nothing to do'; exit 0 }
    $names = @()
    if (Test-Path -LiteralPath $saved) {
        if (-not (Test-DomainOSFile $saved)) { throw "$saved was not written by Domain OS: nothing is changed" }
        $names = @((Get-Content -LiteralPath $saved -Raw -Encoding UTF8 | ConvertFrom-Json).devices)
    }
    $new = @($on | ForEach-Object { $_.InstanceName } | Where-Object { $names -notcontains $_ })
    if ($new.Count -gt 0) {
        $json = @{ devices = @($names + $new | Where-Object { $_ }) } | ConvertTo-Json -Compress
        [System.IO.File]::WriteAllText("$saved.tmp", $json, (New-Object System.Text.UTF8Encoding($false)))
        Move-Item -LiteralPath "$saved.tmp" -Destination $saved -Force
    }
    $done = 0
    foreach ($d in $on) {
        try { Set-CimInstance -InputObject $d -Property @{ Enable = $false } | Out-Null; $done++ }
        catch { Write-Log "Device $($d.InstanceName) keeps power saving (it refused): $($_.Exception.Message)" }
    }
    Write-Log "Power saving switched off on $done of $($on.Count) devices"
    exit 0
} catch {
    Write-Log "FAILED: $($_.Exception.Message)"
    if ($Restore) { exit 1 } else { exit 0 }
}
