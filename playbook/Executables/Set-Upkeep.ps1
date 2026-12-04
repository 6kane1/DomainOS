<#
  Domain OS - weekly upkeep task (since 2.4.8).

  Why: since 2.4.6 Windows' automatic maintenance is off (it starts a batch of idle tasks at random moments). Three jobs
  that ran inside it must not be lost, so Domain OS runs them itself, once a week, only while the PC is idle:
    - drive optimisation (defrag.exe /O: retrim on SSDs, defragmentation on hard disks) - valleyofdoom/PC-Tuning 11.53
      notes this is lost with maintenance off;
    - component store cleanup (DISM /StartComponentCleanup without /ResetBase: installed updates stay removable);
    - a Microsoft Defender quick scan (the scheduled scan may depend on the maintenance window; protection itself is
      never touched - real-time protection, updates and Defender's own settings stay as they are).
  Task: \Domain OS\Weekly upkeep (marker Undo\upkeep.flag), as SYSTEM, Sundays 03:00, runs later if the PC was off, only after 10 idle minutes,
  stops when you come back and goes on next time idle. "Undo Domain OS" (or -Restore) deletes the task.

  Exit code: 0 = done; 1 = the task could not be created (logged, the install goes on); -Restore: 0 = removed or absent.
  Log: %ProgramData%\Domain OS\Logs\install.log
#>
[CmdletBinding()]
param([switch]$Restore)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'DomainOS-Common.ps1')
if (Start-DomainOSElevated $MyInvocation.MyCommand.Path $PSBoundParameters) { exit 0 }
$log = Join-Path $DomainOSData 'Logs\install.log'
function Write-Log([string]$text) { try { Add-Content -Path $log -Value ('{0:yyyy-MM-dd HH:mm:ss}  [Upkeep] {1}' -f (Get-Date), $text) -Encoding UTF8 } catch { }; Write-Host $text }
$taskPath = '\Domain OS\'; $taskName = 'Weekly upkeep'
$mark = Join-Path $DomainOSData 'Undo\upkeep.flag'      # tells Undo there is a task to remove

try {
    New-Item -ItemType Directory -Force -Path (Join-Path $DomainOSData 'Logs') | Out-Null
    if ($Restore) {
        Unregister-ScheduledTask -TaskPath $taskPath -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $mark -Force -ErrorAction SilentlyContinue
        Write-Log 'Weekly upkeep task removed'
        exit 0
    }
    $sys = Join-Path $env:SystemRoot 'System32'
    $mp = Join-Path $env:ProgramFiles 'Windows Defender\MpCmdRun.exe'
    $cmd = '/d /c ""{0}\defrag.exe" /C /O /H & "{0}\Dism.exe" /Online /Cleanup-Image /StartComponentCleanup /Quiet & "{1}" -Scan -ScanType 1"' -f $sys, $mp
    $action = New-ScheduledTaskAction -Execute (Join-Path $sys 'cmd.exe') -Argument $cmd
    $trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday -At '03:00'
    $principal = New-ScheduledTaskPrincipal -UserId 'S-1-5-18' -RunLevel Highest
    $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -RunOnlyIfIdle -IdleDuration (New-TimeSpan -Minutes 10) -IdleWaitTimeout (New-TimeSpan -Days 6) -RestartOnIdle -ExecutionTimeLimit (New-TimeSpan -Hours 3) -MultipleInstances IgnoreNew
    $settings.IdleSettings.StopOnIdleEnd = $true
    Register-ScheduledTask -TaskPath $taskPath -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description 'Domain OS: weekly drive optimisation, component cleanup and a Defender quick scan while the PC is idle (automatic maintenance is off). Removed by Undo Domain OS.' -Force | Out-Null
    New-Item -ItemType Directory -Force -Path (Split-Path $mark) | Out-Null
    Set-Content -LiteralPath $mark -Value 'Weekly upkeep task' -Encoding UTF8
    Write-Log 'Weekly upkeep task created (drive optimisation, component cleanup, Defender quick scan; Sundays 03:00 when idle)'
    exit 0
} catch {
    Write-Log "FAILED: $($_.Exception.Message)"
    if ($Restore) { exit 0 } else { exit 1 }
}
