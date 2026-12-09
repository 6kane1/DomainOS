<#
  Domain OS - "Keep after updates" task (since 2.4.17, owner 2026-12-09).

  Why: a cumulative Windows update (26300.10248 on the owner's PC) removed the feature override that keeps
  CrossDeviceResume.exe from starting (Tasks\interface.yml, HKLM\...\FeatureManagement\Overrides\8\1387020943,
  5 values). Windows resets such overrides when it services itself. This task writes the same 5 values again at every
  start of Windows - only these 5, with the values of the playbook; it reads and changes nothing else. A value Windows
  removed counts again from the next start (feature overrides are read at boot).
  Task: \Domain OS\Keep after updates (marker Undo\keep.flag), as SYSTEM, at startup, no window (reg.exe from cmd.exe).
  "Undo Domain OS" (or -Restore) deletes the task; Undo deletes the 5 values themselves as before.

  Exit code: 0 = done; 1 = the task could not be created (logged, the install goes on); -Restore: 0 = removed or absent.
  Log: %ProgramData%\Domain OS\Logs\install.log
#>
[CmdletBinding()]
param([switch]$Restore)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'DomainOS-Common.ps1')
if (Start-DomainOSElevated $MyInvocation.MyCommand.Path $PSBoundParameters) { exit 0 }
$log = Join-Path $DomainOSData 'Logs\install.log'
function Write-Log([string]$text) { try { Add-Content -Path $log -Value ('{0:yyyy-MM-dd HH:mm:ss}  [Keep] {1}' -f (Get-Date), $text) -Encoding UTF8 } catch { }; Write-Host $text }
$taskPath = '\Domain OS\'; $taskName = 'Keep after updates'
$mark = Join-Path $DomainOSData 'Undo\keep.flag'      # tells Undo there is a task to remove
# the same values as Tasks\interface.yml (lines 27-31); tests compare the two lists
$key = 'HKLM\SYSTEM\CurrentControlSet\Control\FeatureManagement\Overrides\8\1387020943'
$values = [ordered]@{ EnabledState = 1; EnabledStateOptions = 0; Variant = 0; VariantPayload = 0; VariantPayloadKind = 0 }

try {
    New-Item -ItemType Directory -Force -Path (Join-Path $DomainOSData 'Logs') | Out-Null
    if ($Restore) {
        Unregister-ScheduledTask -TaskPath $taskPath -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $mark -Force -ErrorAction SilentlyContinue
        Write-Log 'Keep after updates task removed'
        exit 0
    }
    $sys = Join-Path $env:SystemRoot 'System32'
    $parts = foreach ($n in $values.Keys) { '"{0}\reg.exe" add "{1}" /v {2} /t REG_DWORD /d {3} /f' -f $sys, $key, $n, $values[$n] }
    $cmd = '/d /c "' + ($parts -join ' & ') + '"'
    $action = New-ScheduledTaskAction -Execute (Join-Path $sys 'cmd.exe') -Argument $cmd
    $trigger = New-ScheduledTaskTrigger -AtStartup
    $principal = New-ScheduledTaskPrincipal -UserId 'S-1-5-18' -RunLevel Highest
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 2) -MultipleInstances IgnoreNew
    Register-ScheduledTask -TaskPath $taskPath -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description 'Domain OS: writes again, at every start, the 5 values that keep CrossDeviceResume from starting (Windows updates remove them). Nothing else. Removed by Undo Domain OS.' -Force | Out-Null
    New-Item -ItemType Directory -Force -Path (Split-Path $mark) | Out-Null
    Set-Content -LiteralPath $mark -Value 'Keep after updates task' -Encoding UTF8
    Write-Log 'Keep after updates task created (the CrossDeviceResume feature override, at every start)'
    exit 0
} catch {
    Write-Log "FAILED: $($_.Exception.Message)"
    if ($Restore) { exit 0 } else { exit 1 }
}
