<#
  Domain OS — the Domain OS parts of an install.
    -Part Tools      runs right after Save-State, before any change. Since 2.5.12 nothing is installed as loose scripts:
                     Domain OS Setup carries Check, Undo and the driver guide and unpacks them for each run. This part
                     takes off what versions up to 2.5.11 put on the PC (Program Files\Domain OS\Tools and \Guide, their
                     Start menu shortcuts, the one-time pages), removes Domain Net (2.4.12-2.5.2), checks that the task
                     files give Undo's allow-list, and puts the shortcut "Domain OS Setup" into Start > Domain OS.
                     A playbook without expected.json is a broken build: the install stops here, before any change.
    -Part Scheduler  DomainScheduler.exe + a logon task for every user (highest rights the user has),
                     shortcut "Domain OS Toolbox" in the Start menu and on the desktop
    -Part Finish     the LAST step, after the final check: the line "applied <version>" in history.log
  Log: %ProgramData%\Domain OS\Logs\install.log
#>
[CmdletBinding()]
param([Parameter(Mandatory)][ValidateSet('Tools', 'Scheduler', 'Finish')][string]$Part)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$app = Join-Path $env:ProgramFiles 'Domain OS'
$menu = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Domain OS'
$ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
. (Join-Path $here 'DomainOS-Common.ps1')
$data = $DomainOSData
$log = Join-Path $data 'Logs\install.log'
function Write-Log([string]$text) { try { Add-Content -Path $log -Value ('{0:yyyy-MM-dd HH:mm:ss}  [{1}] {2}' -f (Get-Date), $Part, $text) -Encoding UTF8 } catch { }; Write-Host $text }

function New-Shortcut([string]$name, [string]$target, [string]$arguments, [string]$description, [string]$folder = $menu) {
    $shell = New-Object -ComObject WScript.Shell
    $link = $shell.CreateShortcut((Join-Path $folder "$name.lnk"))
    $link.TargetPath = $target
    $link.Arguments = $arguments
    $link.Description = $description
    $link.WorkingDirectory = $app
    $link.Save()
}

try {
    # The data folder gets its protected permissions (administrators only can change it) before anything is written.
    Protect-DomainOSData
    New-Item -ItemType Directory -Force -Path $app, (Join-Path $data 'Logs'), $menu | Out-Null
    switch ($Part) {
        'Tools' {
            # A new install after "Undo Domain OS" without a restart in between: the cleanup Undo left for the next start
            # (it would delete these folders) goes. (It also checks for a fresh Undo\state.json itself.)
            Unregister-ScheduledTask -TaskName 'Domain OS cleanup after Undo' -Confirm:$false -ErrorAction SilentlyContinue
            # Domain Net (2.4.12-2.5.2) is no longer part of Domain OS: an installed one is taken off on every install/update
            # (DomainOS-Common.ps1, Remove-DomainOSNet). Never stops the install: a problem is logged as WARN.
            try { [void](Remove-DomainOSNet { param($t) Write-Log $t }) } catch { Write-Log "WARN Domain Net: $($_.Exception.Message)" }
            # Since 2.5.12 (owner 2026-12-15) no loose scripts are installed: Domain OS Setup carries Check, Undo, the driver
            # guide and the rest and unpacks them for each run. What versions up to 2.5.11 put here goes: the Tools and
            # Guide folders, their Start menu shortcuts and the one-time pages. Start > Domain OS keeps two shortcuts:
            # Domain OS Setup (Program Files\Domain OS\Setup, copied there by Setup before it starts) and Toolbox.
            foreach ($old in 'First steps (drivers)', "What's new in Domain OS", 'Install runtimes', 'Give Windows Update back its defaults', 'Check Domain OS', 'Undo Domain OS') {
                Remove-Item -LiteralPath (Join-Path $menu "$old.lnk") -Force -ErrorAction SilentlyContinue
            }
            foreach ($t in 'Open the driver guide', "Open What's new") { Unregister-ScheduledTask -TaskPath '\Domain OS\' -TaskName $t -Confirm:$false -ErrorAction SilentlyContinue }
            foreach ($n in 'DomainOS-AppLeftovers', 'DomainOS-AppLeftovers-Max', 'DomainOSGuide', 'DomainOSWhatsNew') { Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce' -Name $n -ErrorAction SilentlyContinue }
            foreach ($d in 'Tools', 'Guide') {
                $p = Join-Path $app $d
                if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction SilentlyContinue; Write-Log "Removed $p (loose scripts of an earlier version)" }
            }
            if (-not (Test-Path -LiteralPath (Join-Path $here 'expected.json'))) { throw 'expected.json is not in the playbook (built without tools/gen-expected.py)' }
            $allow = New-DomainOSAllowListLines (Join-Path $here '..\Configuration\Tasks')
            $fromTasks = @(Get-DomainOSPlaybookItems (Join-Path $here '..\Configuration\Tasks')).Count
            if ($fromTasks -lt 50) { throw "the task files gave only $fromTasks items for the Undo allow-list: they were not read" }
            $setupExe = Join-Path $app 'Setup\DomainOS-Setup.exe'
            if (Test-Path -LiteralPath $setupExe) { New-Shortcut 'Domain OS Setup' $setupExe '' 'Install, check, update and undo Domain OS' }
            else { Write-Log "WARN $setupExe is not there: no Start menu shortcut for Setup (a run without Domain OS Setup)" }
            Write-Log "Start menu: Domain OS Setup and Toolbox ($($allow.Count) items Undo may restore)"
        }
        'Scheduler' {
            $src = Join-Path $here 'DomainScheduler.exe'
            if (-not (Test-Path $src)) { throw 'DomainScheduler.exe is not in the playbook' }
            $exe = Join-Path $app 'DomainScheduler.exe'
            # An earlier version may be running. Stopping is not instant, so wait for the process to end; if the file
            # is still held, move the old one aside (Windows allows renaming a running program) and copy the new one.
            Stop-ScheduledTask -TaskName 'DomainScheduler' -ErrorAction SilentlyContinue
            $running = @(Get-Process -Name 'DomainScheduler' -ErrorAction SilentlyContinue)
            if ($running.Count -gt 0) {
                $running | Stop-Process -Force -ErrorAction SilentlyContinue
                $running | Wait-Process -Timeout 15 -ErrorAction SilentlyContinue
                Write-Log "A running copy of the app was closed ($($running.Count))"
            }
            Get-ChildItem -Path $app -Filter 'DomainScheduler.exe.old*' -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
            # Files Toolbox's own updater keeps next to the program (.prev = the version before an update, .next/.bad
            # after a return or a failed start). The playbook installs one known version, so they go: otherwise
            # "Return to the previous version" would swap in an older (since 2.3.2: the C#) Toolbox over this one.
            foreach ($tail in '.prev', '.next', '.bad') {
                $f = $exe + $tail
                if (Test-Path -LiteralPath $f) {
                    try { Remove-Item -LiteralPath $f -Force -ErrorAction Stop; Write-Log "Removed $f (left by an earlier Toolbox update)" }
                    catch { Write-Log "Could not remove $f ($($_.Exception.Message)); Toolbox may offer to return to it" }
                }
            }
            $copied = $false
            for ($try = 1; $try -le 5 -and -not $copied; $try++) {
                try { Copy-Item -Path $src -Destination $exe -Force; $copied = $true }
                catch { Start-Sleep -Seconds 2 }
            }
            if (-not $copied) {
                Rename-Item -Path $exe -NewName ('DomainScheduler.exe.old' + (Get-Date -Format 'HHmmss'))
                Copy-Item -Path $src -Destination $exe -Force
                Write-Log 'The old file was still in use: it was moved aside and is deleted by the next install'
            }
            # The task is registered for the group Users, so the program starts for whoever signs in.
            # A standard (non-administrator) account cannot elevate silently: there the task does nothing and the
            # program is started by hand. The task XML explains the rest.
            $xml = (Get-Content -Raw -Encoding UTF8 (Join-Path $here 'DomainScheduler-Task.xml')).Replace('{EXE}', [Security.SecurityElement]::Escape($exe))
            Register-ScheduledTask -TaskName 'DomainScheduler' -Xml $xml -Force | Out-Null
            $task = Get-ScheduledTask -TaskName 'DomainScheduler'
            if ($task.Actions[0].Execute -ne $exe) { throw 'the autostart task read back differs' }
            $about = 'Domain OS Toolbox: DomainScheduler, system changes, drivers, network, power, graphics card'
            Remove-Item -Force -ErrorAction SilentlyContinue (Join-Path $menu 'Domain OS.lnk')   # name used before 0.6.2
            New-Shortcut 'Domain OS Toolbox' $exe '' $about
            # The same shortcut on the desktop of every account (Public Desktop).
            New-Shortcut 'Domain OS Toolbox' $exe '' $about ([Environment]::GetFolderPath('CommonDesktopDirectory'))
            Write-Log "DomainScheduler installed, autostart task registered and read back ($exe)"
            # Domain Dock (2.4.9-2.4.15) is put aside since 2.4.16 (owner 2026-12-09): no longer installed. A dock an earlier
            # version set up is taken off: its own --restore (the Windows taskbar and Start back as they were), stopped,
            # its autostart value (every account) and logon task removed, DomainDock.exe deleted. The Windows-key
            # remapping of Toolbox ("Windows Start menu off completely") is put back by the block below.
            $dockExe = Join-Path $app 'DomainDock.exe'
            if (Test-Path -LiteralPath $dockExe) {
                try {
                    $p = Start-Process -FilePath $dockExe -ArgumentList '--restore' -PassThru -WindowStyle Hidden -ErrorAction Stop
                    if (-not $p.WaitForExit(15000)) { Write-Log 'Domain Dock --restore: no answer within 15 s' }
                } catch { Write-Log "Domain Dock --restore: $($_.Exception.Message)" }
                Get-Process -Name 'DomainDock' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue   # its guard restores too
                Start-Sleep -Milliseconds 800
                Remove-Item -LiteralPath $dockExe -Force -ErrorAction SilentlyContinue
                Write-Log 'Domain Dock taken off: the Windows taskbar and Start are back, DomainDock.exe removed.'
            }
            foreach ($root in @('HKCU:') + @(Get-ChildItem 'Registry::HKEY_USERS' -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match '^S-1-(5-21|12-1)-[\d-]+$' } | ForEach-Object { "Registry::HKEY_USERS\$($_.PSChildName)" })) {
                Remove-ItemProperty -Path "$root\Software\Microsoft\Windows\CurrentVersion\Run" -Name 'Domain Dock' -ErrorAction SilentlyContinue
            }
            Get-ScheduledTask -TaskPath '\Domain OS\' -TaskName 'Domain Dock' -ErrorAction SilentlyContinue | Unregister-ScheduledTask -Confirm:$false -ErrorAction SilentlyContinue
            # "Windows Start menu off completely" (Toolbox, for the dock): both Windows keys were remapped to F24 with Windows'
            # own Scancode Map; the PC's own value is kept in HKLM\SOFTWARE\Domain OS\Toolbox\ScancodeMapBefore. Put back here
            # (the same rule as Undo); the keys return after the restart that ends the install.
            $kbKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Keyboard Layout'; $tbKey = 'HKLM:\SOFTWARE\Domain OS\Toolbox'
            $map = (Get-ItemProperty -LiteralPath $kbKey -Name 'Scancode Map' -ErrorAction SilentlyContinue).'Scancode Map'
            $remapOurs = @([uint32]3764060278, [uint32]3764125814)   # 0xE05B0076, 0xE05C0076
            $entries = @()
            if ($map -and $map.Length -ge 16) { $n = [BitConverter]::ToUInt32($map, 8); for ($i = 0; $i -lt $n - 1 -and 12 + $i * 4 + 4 -le $map.Length; $i++) { $entries += [BitConverter]::ToUInt32($map, 12 + $i * 4) } }
            if (@($entries | Where-Object { $remapOurs -contains $_ }).Count -gt 0) {
                $before = Get-ItemProperty -LiteralPath $tbKey -Name 'ScancodeMapBefore' -ErrorAction SilentlyContinue
                if ($before -and $before.ScancodeMapBefore -is [byte[]]) { Set-ItemProperty -LiteralPath $kbKey -Name 'Scancode Map' -Value ([byte[]]$before.ScancodeMapBefore) -Type Binary }
                else {
                    $rest = @($entries | Where-Object { $remapOurs -notcontains $_ })
                    if ($rest.Count -eq 0) { Remove-ItemProperty -LiteralPath $kbKey -Name 'Scancode Map' }
                    else {
                        $b = New-Object byte[] (12 + ($rest.Count + 1) * 4); [BitConverter]::GetBytes([uint32]($rest.Count + 1)).CopyTo($b, 8)
                        for ($i = 0; $i -lt $rest.Count; $i++) { [BitConverter]::GetBytes([uint32]$rest[$i]).CopyTo($b, 12 + $i * 4) }
                        Set-ItemProperty -LiteralPath $kbKey -Name 'Scancode Map' -Value $b -Type Binary
                    }
                }
                Remove-ItemProperty -LiteralPath $tbKey -Name 'ScancodeMapBefore' -ErrorAction SilentlyContinue
                Write-Log 'Windows keys: the Toolbox key remapping is put back (the keys work again after the restart).'
            }
        }
        'Finish' {
            # Only now the install counts as done (Save-State.ps1 wrote "started" before the first change). Toolbox, Setup and
            # Check read this line.
            $version = ''
            $conf = Join-Path $here '..\playbook.conf'
            if ((Test-Path -LiteralPath $conf) -and ((Get-Content -Raw -Encoding UTF8 $conf) -match '<Version>([^<]+)</Version>')) { $version = $Matches[1] }
            if (-not $version) { throw 'the version of this playbook is unknown' }
            Add-Content -Path (Join-Path $data 'history.log') -Value ('{0:yyyy-MM-dd HH:mm:ss}  applied  {1}' -f (Get-Date), $version) -Encoding UTF8 -ErrorAction Stop
            Write-Log "Domain OS $version is applied (history.log)"
        }
    }
    exit 0
} catch {
    Write-Log "FAILED: $($_.Exception.Message)"
    exit 1
}
