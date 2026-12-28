<#
  Domain OS — the Distributed Link Tracking Client service (TrkWks): registered again where an earlier version deleted it.

  Versions 1.6.7–2.1.0 deleted this service after saving its registration to %ProgramData%\Domain OS\Undo\TrkWks.reg. On
  such a PC the saved registration (the PC's own original) is written back. The file is used only when Domain OS wrote
  it (owner SYSTEM / Administrators / TrustedInstaller), and it is read value by value: only the TrkWks key, and only
  Windows' own svchost.exe / trkwks.dll as its program (DomainOS-Common.ps1, Import-DomainOSRegFile).
  A service that is there is not touched (2.1.1–2.5.10 set it to Automatic on every install, without saving what the
  owner of the PC had chosen); a start type an earlier version changed is put back by Restore-Defaults.ps1.
  Windows' service manager knows a registration written back only after the next start: the service starts after the
  restart.
  Exit code: 0 = done or nothing to do; 1 = the saved copy was refused or could not be written (the install stops, main.yml
  handleExitCodes).

  Log: %ProgramData%\Domain OS\Logs\install.log
#>
$ErrorActionPreference = 'SilentlyContinue'
. (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'DomainOS-Common.ps1')
$data = $DomainOSData
New-Item -ItemType Directory -Force -Path (Join-Path $data 'Logs') | Out-Null
$log = Join-Path $data 'Logs\install.log'
$backup = Join-Path $data 'Undo\TrkWks.reg'
$key = 'HKLM:\SYSTEM\CurrentControlSet\Services\TrkWks'
function Write-Log([string]$text) { Add-Content -Path $log -Value ('{0:yyyy-MM-dd HH:mm:ss}  [TrkWks] {1}' -f (Get-Date), $text) -Encoding UTF8; Write-Host $text }

if (Test-Path $key) { Write-Log 'The service is there: left as it is'; exit 0 }
if (-not (Test-Path $backup)) { Write-Log 'Not present and no saved copy: nothing to do'; exit 0 }
try {
    $n = Import-DomainOSRegFile $backup $DomainOSTrkWksKey $DomainOSTrkWksCheck
    if ($n -lt 1 -or -not (Test-Path $key)) { throw 'the registration is not there after writing it' }
    # The copy was made after some versions had set the start type to disabled: Windows' default then.
    if ([int](Get-ItemProperty -Path $key).Start -eq 4) { Set-ItemProperty -Path $key -Name 'Start' -Value 2 -Type DWord -ErrorAction Stop }
    Write-Log "Registration put back from the saved copy, $n values (an earlier version had deleted the service); it starts after the restart"
    exit 0
} catch {
    Write-Log "FAILED: the saved registration $backup was not used ($($_.Exception.Message)): the service stays absent. If that file is not from Domain OS, delete it and install Domain OS again with Domain OS Setup."
    exit 1
}
