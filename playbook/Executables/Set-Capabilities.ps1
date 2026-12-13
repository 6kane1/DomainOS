<#
  Domain OS - removes Windows components (capabilities) for hardware the PC does not have (since 2.5.7, options).

      Set-Capabilities.ps1 -Group Face      option cap-no-face: Windows Hello face recognition (Hello.Face.*)
      Set-Capabilities.ps1 -Group FaxScan   option cap-no-fax: Windows Fax and Scan (Print.Fax.Scan, with the Fax service)
      Set-Capabilities.ps1 -Restore         "Undo Domain OS": installs again every capability this script removed
      Set-Capabilities.ps1 -Restore -Group Face | FaxScan   only that group (an update without the option)

  What: Get-WindowsCapability -Online lists the capabilities of the group that are installed; their names are saved
  FIRST (merged with earlier runs, the first record of a name wins) to %ProgramData%\Domain OS\Undo\capabilities.json,
  then each is removed with Remove-WindowsCapability -Online. A capability that is not on this Windows, or already
  removed, is nothing to do. Some removals finish only after a restart (the install ends with one).
  -Restore installs the saved names again with Add-WindowsCapability -Online. Windows takes the files from Windows
  Update (Features on Demand), so this needs a connection; without one, or when Windows Update cannot deliver the
  component, it is reported and left to the user: Settings > System > Optional features > "Add an optional feature"
  ("Windows Hello Face", "Windows Fax and Scan"). Its name stays on the list for the next try.

  Exit code: 0 = done or nothing to do; 1 = a capability could not be removed or the list could not be read
  (services.yml: handleExitCodes '!0': Log, never stops the install; Check-DomainOS warns while one is still installed).
  -Restore: 0 = everything back or nothing saved; 2 = some could not be installed (named in the log and on screen,
  Undo lists them and does not count them as failed: they are added in Settings); 1 = the saved list cannot be used.
  Log: %ProgramData%\Domain OS\Logs\install.log
  Windows PowerShell 5.1 syntax only.
#>
[CmdletBinding()]
param([ValidateSet('Face', 'FaxScan')][string]$Group = '', [switch]$Restore)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
. (Join-Path $PSScriptRoot 'DomainOS-Common.ps1')
if (Start-DomainOSElevated $MyInvocation.MyCommand.Path $PSBoundParameters) { exit 0 }
$data = $DomainOSData
$saved = Join-Path $data 'Undo\capabilities.json'
$log = Join-Path $data 'Logs\install.log'
function Write-Log([string]$text) { try { Add-Content -Path $log -Value ('{0:yyyy-MM-dd HH:mm:ss}  [Capabilities] {1}' -f (Get-Date), $text) -Encoding UTF8 } catch { }; Write-Host $text }

# The capability names of each group (wildcards on the name before "~~~~").
$patterns = @{ 'Face' = @('Hello.Face.*'); 'FaxScan' = @('Print.Fax.Scan~*') }
$settingsName = @{ 'Face' = 'Windows Hello Face'; 'FaxScan' = 'Windows Fax and Scan' }

function Read-Saved {
    if (-not (Test-Path -LiteralPath $saved)) { return @() }
    if (-not (Test-DomainOSFile $saved)) { throw "$saved was not written by Domain OS: not used" }
    $j = Get-Content -LiteralPath $saved -Raw -Encoding UTF8 | ConvertFrom-Json
    # Only names of the groups above: the file cannot make Undo install anything else.
    return @(@($j.removed) | ForEach-Object { [string]$_ } | Where-Object {
        $n = $_; $n -match '^[\w\.\-~]+$' -and (@($patterns.Values | ForEach-Object { $_ } | Where-Object { $n -like $_ }).Count -gt 0)
    } | Select-Object -Unique)
}

try {
    Protect-DomainOSData
    New-Item -ItemType Directory -Force -Path (Join-Path $data 'Logs'), (Join-Path $data 'Undo') | Out-Null

    if ($Restore) {
        $all = @(Read-Saved)
        $names = @($all | Where-Object { $n = $_; -not $Group -or @($patterns[$Group] | Where-Object { $n -like $_ }).Count -gt 0 })
        $rest = @($all | Where-Object { $names -notcontains $_ })
        if ($names.Count -eq 0) { exit 0 }
        $left = @()
        foreach ($n in $names) {
            try {
                $c = Get-WindowsCapability -Online -Name $n -ErrorAction Stop
                if ($c -and [string]$c.State -eq 'Installed') { continue }
                Add-WindowsCapability -Online -Name $n -ErrorAction Stop | Out-Null
                Write-Log "Installed again: $n"
            } catch { $left += $n; Write-Log "Could not install $n again ($($_.Exception.Message))" }
        }
        # What could not be installed stays on the list for the next try (an update without the option, then Undo).
        $rest = @($rest + $left)
        if ($rest.Count -gt 0) { [System.IO.File]::WriteAllText($saved, (@{ removed = $rest } | ConvertTo-Json -Compress), (New-Object System.Text.UTF8Encoding($false))) }
        else { Remove-Item -LiteralPath $saved -Force }
        if ($left.Count -gt 0) {
            Write-Log ('Not installed again (needs Windows Update): ' + ($left -join ', ') + '. Add them in Settings > System > Optional features > "Add an optional feature" (Windows Hello Face / Windows Fax and Scan).')
            exit 2
        }
        Write-Log "Components installed again: $($names.Count) (some finish after a restart)"
        exit 0
    }

    if (-not $Group) { throw 'no -Group given (Face or FaxScan)' }
    $all = @(Get-WindowsCapability -Online -ErrorAction Stop)
    $hits = @($all | Where-Object { $c = $_; [string]$c.State -eq 'Installed' -and @($patterns[$Group] | Where-Object { $c.Name -like $_ }).Count -gt 0 })
    if ($hits.Count -eq 0) { Write-Log "$($settingsName[$Group]): not installed on this Windows, nothing to do"; exit 0 }

    # Saved before the first removal; earlier records stay.
    $list = New-Object System.Collections.Generic.List[string]
    foreach ($n in @(Read-Saved)) { $list.Add($n) }
    foreach ($c in $hits) { if (-not $list.Contains([string]$c.Name)) { $list.Add([string]$c.Name) } }
    $json = @{ removed = @($list) } | ConvertTo-Json -Compress
    [System.IO.File]::WriteAllText($saved, $json, (New-Object System.Text.UTF8Encoding($false)))

    $bad = 0
    foreach ($c in $hits) {
        try {
            $r = Remove-WindowsCapability -Online -Name $c.Name -ErrorAction Stop
            $note = if ($r -and $r.RestartNeeded) { ' (finishes after the restart)' } else { '' }
            Write-Log "Removed $($c.Name)$note"
        } catch { $bad++; Write-Log "FAILED to remove $($c.Name): $($_.Exception.Message)" }
    }
    if ($bad -gt 0) { Write-Log "$bad component(s) of $($settingsName[$Group]) could not be removed (the install goes on)"; exit 1 }
    exit 0
} catch {
    Write-Log "FAILED: $($_.Exception.Message)"
    exit 1
}
