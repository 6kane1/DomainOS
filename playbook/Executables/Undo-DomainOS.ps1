<#
  Domain OS — puts Windows back to what it was before the playbook and removes everything Domain OS added, without
  reinstalling.

  Restored from the state saved before the first change: every registry value, service start-up type and
  scheduled task the playbook touched, hibernation, and OneDrive. Removed apps are NOT part of Windows any more:
  the script lists them for you to install from the Microsoft Store, and installs the Store itself again if it
  was removed. The lock screen goes back to what it was; when that was Windows Spotlight (the Windows default),
  Spotlight is switched on again and no fixed picture is left behind (since 2.5.3).

  Removed (since 2.5.3 always, no switch needed): the Domain OS app (Toolbox; its own full reset runs FIRST: priorities,
  power, devices, its settings and data), its autostart task and desktop shortcut, Domain Net if a version up to 2.5.2
  installed it (closed, its driver unloaded, its task, shortcut and folders), the Domain OS Setup after-restart task, the right-click menu entries, the Weekly upkeep
  and Keep after updates tasks, the pictures in C:\Windows\Web\Wallpaper\Domain OS. After a COMPLETE Undo (no FAILED
  line) also: the Start menu folder "Domain OS", every task under \Domain OS\ and the folder itself,
  HKLM\SOFTWARE\Domain OS, and the folders "C:\Program Files\Domain OS", "C:\ProgramData\Domain OS" and
  "C:\ProgramData\Domain OS Toolbox". Undo runs from Program Files\Domain OS, so those folders are deleted right after
  it ends by a one-shot SYSTEM scheduled task ("Domain OS cleanup after Undo"); what is still in use then goes at the
  next start of Windows, after which the task removes itself. The task deletes nothing when a new install has saved
  a fresh state meanwhile.
  The log is copied to the desktop first: "Domain OS undo log.txt".
  Updates from every released version are covered (the lists in DomainOS-Common.ps1). A saved item this version of Undo does
  not know is never written (it could be planted) and, when it differs from what is there now, Undo is NOT complete: the
  saved state stays, as with a FAILED line (since 2.5.11; until 2.5.10 such items were skipped and the state deleted).
  When something FAILED, the saved original state (ProgramData\Domain OS), the tools (Program Files\Domain OS) and the
  Start menu folder are KEPT: restart and run Undo again.

      -RemoveTools   accepted for old shortcuts; has no effect any more (the removal above is the default)
      -WhatIf        shows what would be done, changes nothing (also when the script asks for administrator rights;
                     "Check Domain OS" runs it this way as a dry run)

  Safety: the saved files are used only when SYSTEM, Administrators or TrustedInstaller own them (a standard
  account cannot plant an "original state"), and only registry values, services and tasks the playbook's task files
  can touch are restored (undo-allowlist.txt next to this script). Saved .reg exports are read value by value and
  written only under the key they came from.
  Services and tasks that administrators may not change back (they belong to TrustedInstaller or SYSTEM) are
  restored by Undo-AsSystem.ps1, started once as SYSTEM through a one-shot scheduled task that is removed again.
  Defender, SmartScreen, VBS/HVCI and SysMain are not touched beyond putting back what the playbook changed.

  Per-user settings (HKCU) are restored for the account that runs this script only. AME Wizard writes the playbook's
  per-user settings into every account on the PC and into the default profile for new accounts; other accounts keep
  them (see README, "Undo").
  Windows components removed by the options "No face sign-in" / "No fax and scan" (2.5.7) are installed again with
  Add-WindowsCapability (needs Windows Update); when that is not possible they are listed for Settings > System >
  Optional features. Quick Assist (removed always since 2.5.7) is an app: listed, install it from the Microsoft Store.
  Not restored: OneDrive for accounts created later, Windows Update's to-do entries for Dev Home / Outlook /
  Cross Device (they come back with the next feature update), installed runtimes (uninstall them in Settings > Apps
  if you want).
  Log: %ProgramData%\Domain OS\Logs\undo.log while it runs, then on the desktop ("Domain OS undo log.txt").
#>
[CmdletBinding(SupportsShouldProcess)]
param([switch]$RemoveTools)   # kept so shortcuts of versions up to 2.5.2 still work; the full removal is the default now

$ErrorActionPreference = 'SilentlyContinue'
$common = Join-Path $PSScriptRoot 'DomainOS-Common.ps1'
if (-not (Test-Path -LiteralPath $common)) { Write-Host "DomainOS-Common.ps1 is missing next to this script: nothing was changed. Install Domain OS again with Domain OS Setup to reinstall the tools."; Start-Sleep -Seconds 8; exit 1 }
. $common
# Not elevated: start again as administrator with the same switches (-WhatIf and -RemoveTools included).
if (Start-DomainOSElevated $MyInvocation.MyCommand.Path $PSBoundParameters) { exit 0 }
Disable-DomainOSQuickEdit

$ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$undoDir = Join-Path $DomainOSData 'Undo'
$file = Join-Path $undoDir 'state.json'
$log = Join-Path $DomainOSData 'Logs\undo.log'
function Write-Log([string]$text) { try { Add-Content -Path $log -Value ('{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $text) -Encoding UTF8 } catch { }; Write-Host $text }
# (Skipped with -WhatIf, which changes nothing.)
if (-not $WhatIfPreference) {
    try { Protect-DomainOSData; New-Item -ItemType Directory -Force -Path (Join-Path $DomainOSData 'Logs') | Out-Null }
    catch { Write-Host "The permissions of $DomainOSData could not be checked ($($_.Exception.Message)); saved files are still checked one by one." }
}

if (-not (Test-Path -LiteralPath $file)) {
    Write-Log 'No saved state was found (%ProgramData%\Domain OS\Undo\state.json). The playbook was applied without it, or the file was deleted: nothing can be restored automatically.'
    Start-Sleep -Seconds 8
    exit 1
}
$state = $null
if (Test-DomainOSFile $file) { try { $state = Repair-DomainOSState (Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop) } catch { $state = $null } }
if (-not $state -or -not $state.saved) {
    Write-Log 'The saved state cannot be used (see the line above, or the file is damaged): nothing was changed. state.original.json in the same folder is a second copy of the original.'
    Start-Sleep -Seconds 10
    exit 1
}
Write-Log "--- Undo Domain OS $(@($state.versions) -join ', ') (state saved $($state.saved) by $($state.user)) ---"
if ($state.user -ne (Get-DomainOSUser).Full -and $state.user -ne "$env:USERDOMAIN\$env:COMPUTERNAME`$") { Write-Log "Note: the state was saved for $($state.user). Per-user settings are restored for $env:USERDOMAIN\$env:USERNAME." }

function PsPath([string]$p) { $p -replace '^HKLM\\', 'Registry::HKEY_LOCAL_MACHINE\' -replace '^HKCU\\', 'Registry::HKEY_CURRENT_USER\' }
$done = 0; $failed = 0; $skipped = 0
$sysWork = New-Object System.Collections.Generic.List[object]

# Runs Undo-AsSystem.ps1 as SYSTEM for the given items; returns @{ Done; Failed } and logs every item.
function Invoke-DomainOSUndoAsSystem($items) {
    $res = @{ Done = 0; Failed = 0 }
    $script = Join-Path $PSScriptRoot 'Undo-AsSystem.ps1'
    $box = Join-Path $undoDir 'system'
    $taskName = 'Domain OS Undo (SYSTEM, one-shot)'
    try {
        if (-not (Test-DomainOSFile $script)) { throw 'Undo-AsSystem.ps1 is missing next to this script or not trusted (install Domain OS again with Domain OS Setup to reinstall the tools)' }
        if (Test-Path -LiteralPath $box) { Remove-Item -LiteralPath $box -Recurse -Force -ErrorAction Stop }
        New-Item -ItemType Directory -Path $box -Force -ErrorAction Stop | Out-Null
        Set-DomainOSFolderAcl $box @()                        # SYSTEM and Administrators only
        $work = Join-Path $box 'work.json'; $result = Join-Path $box 'result.json'
        ConvertTo-Json -InputObject @($items) -Depth 3 | Set-Content -LiteralPath $work -Encoding UTF8 -ErrorAction Stop
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
        $action = New-ScheduledTaskAction -Execute $ps -Argument "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$script`" -Work `"$work`" -Result `"$result`""
        $principal = New-ScheduledTaskPrincipal -UserId 'S-1-5-18' -LogonType ServiceAccount -RunLevel Highest
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
        Register-ScheduledTask -TaskName $taskName -Action $action -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
        try {
            Start-ScheduledTask -TaskName $taskName -ErrorAction Stop
            $until = (Get-Date).AddMinutes(3)
            while (-not (Test-Path -LiteralPath $result) -and (Get-Date) -lt $until) { Start-Sleep -Milliseconds 500 }
        } finally { Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue }
        if (-not (Test-DomainOSFile $result)) { throw 'the SYSTEM step gave no answer within 3 minutes' }
        $answers = @(Get-Content -LiteralPath $result -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ })   # 5.1 emits a JSON array as ONE object: enumerate it
        foreach ($i in $items) {
            $a = $answers | Where-Object { $_.kind -eq $i.kind -and $_.name -eq $i.name } | Select-Object -First 1
            $what = switch ($i.kind) { 'S' { 'service' } 'R' { 'registry' } default { 'task' } }
            if ($a -and $a.ok) { $res.Done++; Write-Log "$what $($i.name): restored as SYSTEM" }
            else {
                $why = if ($a) { $a.error } else { (@($answers | Where-Object { $_.kind -eq 'X' }) | ForEach-Object { $_.error }) -join '; ' }
                $res.Failed++; Write-Log "FAILED $what $($i.name) (also as SYSTEM): $why"
            }
        }
    } catch {
        $res.Failed += @($items).Count
        Write-Log "FAILED the SYSTEM step for $(@($items).Count) item(s): $($_.Exception.Message)"
    } finally { Remove-Item -LiteralPath $box -Recurse -Force -ErrorAction SilentlyContinue }
    return $res
}
$allowed = Get-DomainOSAllowList $PSScriptRoot
if (-not $allowed) {
    $failed++
    Write-Log 'FAILED: the list of what Undo may restore (undo-allowlist.txt next to this script) is missing or not trusted, so registry values, services and tasks are not restored. Install Domain OS again with Domain OS Setup (it reinstalls the tools; the original state is kept) and run Undo again.'
}

# ---- Toolbox: its own full reset runs FIRST, so the playbook's values below are the last word --------------------
# (always since 2.5.3; before, only with -RemoveTools). The reset deletes HKLM\SOFTWARE\Domain OS\Toolbox, which holds
# the PC's own Windows-key remapping (ScancodeMapBefore): it is read here, before the reset, for the block further down.
$tbExe = Join-Path $env:ProgramFiles 'Domain OS\DomainScheduler.exe'
$scancodeBefore = (Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Domain OS\Toolbox' -Name 'ScancodeMapBefore' -ErrorAction SilentlyContinue).ScancodeMapBefore
$toolboxReset = $false; $toolboxKept = $false
$toolboxData = Join-Path $env:ProgramData 'Domain OS Toolbox'
$toolboxBackups = @('irq-backup.json', 'irq-auto-backup.json', 'device-boot-guard.json', 'nvidia-backup.json', 'reserved-cpusets.bak', 'system-changes-backup.json', 'startup-removed.json', 'gpu-undervolt.json')
if ((Test-Path -LiteralPath $tbExe) -and $PSCmdlet.ShouldProcess('Domain OS app', 'full reset (priorities, power, overclocking, devices, its settings and data)')) {
    Get-Process -Name 'DomainScheduler' | Stop-Process -Force
    Start-Sleep -Seconds 1
    try {
        $p = Start-Process -FilePath $tbExe -ArgumentList '--uninstall' -PassThru -WindowStyle Hidden -ErrorAction Stop
        $null = $p.Handle   # Windows PowerShell 5.1 knows the exit code only when the handle was opened while it ran
        if ($p.WaitForExit(90000)) {
            # Toolbox 2.1.1-test7 and later: 0 = everything is back, 1 = something is not, its backup was kept (also when a game
            # runs: the reset is refused then). Older versions always answer 0. No code: the backups left in the folder decide.
            $toolboxReset = $true     # it ran or said no: the devices are not touched a second time below
            $kept = @($toolboxBackups | Where-Object { Test-Path -LiteralPath (Join-Path $toolboxData $_) })
            if ($p.ExitCode -eq 0 -or ($null -eq $p.ExitCode -and $kept.Count -eq 0)) { $done++; Write-Log 'Toolbox: full reset done.' }
            else {
                $toolboxKept = $true; $failed++
                Write-Log "FAILED Toolbox full reset: not everything could be put back (graphics card, NVIDIA driver, interrupts, reserved cores, system changes or autostart entries). Its backups are KEPT in $toolboxData$(if ($kept.Count) { ': ' + ($kept -join ', ') }). If a game is running, close the game and run Undo Domain OS again."
            }
        }
        else { $failed++; Write-Log 'FAILED Toolbox full reset: no answer within 90 s' }
    } catch { $failed++; Write-Log "FAILED Toolbox full reset: $($_.Exception.Message)" }
}

# A saved entry that is not on the allow-list is not written. It only counts when Windows does not hold that state already.
function Test-AsSaved($r) {
    if ($r.path -notmatch '^(HKLM|HKCU)\\') { return $false }
    $k = Get-Item -LiteralPath (PsPath $r.path)
    $has = $k -and $k.GetValueNames() -contains $r.name
    if (-not $r.exists) { return (-not $has) }
    return ($has -and $k.GetValueKind($r.name).ToString() -eq $r.kind -and (ConvertTo-DomainOSDataText $r.kind $k.GetValue($r.name, $null, 'DoNotExpandEnvironmentNames')) -ceq (ConvertTo-DomainOSDataText $r.kind $r.data))
}

# ---- registry: the value it had, or no value if it had none -------------------------------------------------
$kinds = @('String', 'ExpandString', 'DWord', 'QWord', 'MultiString', 'Binary')
foreach ($r in $state.registry) {
    if (-not $allowed) { break }
    if (-not $allowed["R|$($r.path)|$($r.name)"] -or $r.path -notmatch '^(HKLM|HKCU)\\') {
        if ($r.unreadable -or (Test-AsSaved $r)) { continue }
        $skipped++; Write-Log "Skipped $($r.path)\$($r.name): not a value this version of Undo knows; it is not put back"; continue
    }
    if ($r.unreadable) { Write-Log "Skipped $($r.path)\$($r.name): it could not be read when the state was saved, so it is left as it is"; continue }
    $path = PsPath $r.path
    try {
        if ($r.exists) {
            if ($kinds -notcontains $r.kind) { throw "unexpected value type '$($r.kind)'" }
            if ($PSCmdlet.ShouldProcess("$($r.path)\$($r.name)", "restore $($r.data)")) {
                if (-not (Test-Path -LiteralPath $path)) { New-Item -Path $path -Force -ErrorAction Stop | Out-Null }
                $data = switch ($r.kind) { 'MultiString' { [string[]]@($r.data) } 'Binary' { [byte[]]@($r.data) } 'DWord' { [int]$r.data } 'QWord' { [long]$r.data } default { [string]$r.data } }
                New-ItemProperty -LiteralPath $path -Name $r.name -Value $data -PropertyType $r.kind -Force -ErrorAction Stop | Out-Null
                $done++
            }
        } elseif ((Test-Path -LiteralPath $path) -and ((Get-Item -LiteralPath $path).GetValueNames() -contains $r.name)) {
            # (a key that is not there holds no value; earlier versions failed on it here, e.g. on a policy key of an
            # option that was not ticked)
            if ($PSCmdlet.ShouldProcess("$($r.path)\$($r.name)", 'remove (it did not exist)')) {
                Remove-ItemProperty -LiteralPath $path -Name $r.name -Force -ErrorAction Stop
                $done++
            }
        }
    } catch {
        $denied = $_.Exception -is [System.UnauthorizedAccessException] -or $_.Exception -is [System.Security.SecurityException] -or
                  $_.Exception.InnerException -is [System.UnauthorizedAccessException] -or $_.Exception.InnerException -is [System.Security.SecurityException]
        if ($denied -and $r.path -like 'HKLM\*') {
            # The key belongs to TrustedInstaller (the playbook is applied with its rights). Tried again as SYSTEM below.
            $sysWork.Add([pscustomobject]@{ kind = 'R'; name = "$($r.path)\$($r.name)"; path = $r.path; value = $r.name; exists = [bool]$r.exists; type = [string]$r.kind; data = $r.data })
            Write-Log "registry $($r.path)\$($r.name): not allowed for administrators ($($_.Exception.Message)); tried again as SYSTEM"
        } else { $failed++; Write-Log "FAILED registry $($r.path)\$($r.name): $($_.Exception.Message)" }
    }
}

# The key of the CrossDeviceResume switch is Domain OS's own. Windows can add a value to it (TelemetryFlags, seen on 26H2): the
# key goes when nothing else is left in it. Best effort, an empty switch changes nothing.
$ovKey = 'Registry::HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\FeatureManagement\Overrides\8\1387020943'
$ovWas = $state.registry | Where-Object { $_.path -like '*\Overrides\8\1387020943' -and $_.name -eq 'EnabledState' } | Select-Object -First 1
if ($allowed -and $ovWas -and $ovWas.exists -eq $false -and (Test-Path -LiteralPath $ovKey) -and @((Get-Item -LiteralPath $ovKey).GetValueNames() | Where-Object { $_ -ne 'TelemetryFlags' }).Count -eq 0) {
    if ($PSCmdlet.ShouldProcess($ovKey, 'delete (the empty switch Domain OS made)')) { Remove-Item -LiteralPath $ovKey -Force }
}

# ---- the link tracking service, deleted by versions 1.6.7-2.1.0: registered again from its backup --------------
$trk = Join-Path $undoDir 'TrkWks.reg'
if ((Test-Path -LiteralPath $trk) -and -not (Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Services\TrkWks') -and $PSCmdlet.ShouldProcess('TrkWks', 'register the service again')) {
    try {
        $n = Import-DomainOSRegFile $trk $DomainOSTrkWksKey $DomainOSTrkWksCheck
        $done++; Write-Log "service TrkWks registered again ($n values; it starts after the restart)"
    } catch { $failed++; Write-Log "FAILED service TrkWks: the backup was not used ($($_.Exception.Message))" }
}

# ---- Windows components removed by the options cap-no-face / cap-no-fax (Set-Capabilities.ps1, since 2.5.7) -------
# Before the services, so the Fax service that comes back with "Fax and Scan" gets its saved start type below.
# Add-WindowsCapability needs Windows Update; a component it cannot install is listed (Settings > System > Optional
# features > Add) and does not count as a failure: Undo cannot do more for it and must still finish.
$capScript = Join-Path $PSScriptRoot 'Set-Capabilities.ps1'
$capLeft = $false
if ((Test-Path (Join-Path $undoDir 'capabilities.json')) -and (Test-Path $capScript) -and $PSCmdlet.ShouldProcess('removed Windows components (face sign-in, Fax and Scan)', 'install again')) {
    & $ps -NoProfile -ExecutionPolicy Bypass -File $capScript -Restore
    switch ($LASTEXITCODE) {
        0 { $done++; Write-Log 'Removed Windows components installed again.' }
        2 { $capLeft = $true; Write-Log 'Some removed Windows components could not be installed again (no Windows Update connection?): add them in Settings > System > Optional features > "Add an optional feature" (Windows Hello Face, Windows Fax and Scan). See install.log.' }
        default { $failed++; Write-Log "FAILED removed Windows components (exit code $LASTEXITCODE, see install.log)" }
    }
}

# ---- services: the start-up type they had -------------------------------------------------------------------
foreach ($s in $state.services) {
    if (-not $allowed) { break }
    if (-not $allowed["S|$($s.name)"] -or $s.name -notmatch '^[\w\.\-]+$') {
        $there = if ($s.name -match '^[\w\.\-]+$') { (Get-ItemProperty -LiteralPath "Registry::HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\$($s.name)").Start }
        if ($s.unreadable -or ($null -ne $there -and $there -eq $s.start)) { continue }
        $skipped++; Write-Log "Skipped service $($s.name): not one this version of Undo knows; it is not put back"; continue
    }
    if ($s.unreadable -or $null -eq $s.start -or [int]$s.start -lt 0 -or [int]$s.start -gt 4) { Write-Log "Skipped service $($s.name): no usable saved start type"; continue }
    $key = "Registry::HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\$($s.name)"
    $now = (Get-ItemProperty -LiteralPath $key).Start
    if ($null -eq $now -or [int]$now -eq [int]$s.start) { continue }
    try {
        if ($PSCmdlet.ShouldProcess($s.name, "start-up type $now -> $($s.start)")) {
            Set-ItemProperty -LiteralPath $key -Name 'Start' -Value ([int]$s.start) -Type DWord -ErrorAction Stop
            if ($s.running) {
                # The service manager keeps its own copy of the start type (Domain OS Setup changes it through the manager):
                # with the registry alone it still says "disabled" until the restart and refuses the start.
                $type = @{ 2 = 'Automatic'; 3 = 'Manual' }[[int]$s.start]
                if ($type) { try { Set-Service -Name $s.name -StartupType $type -ErrorAction Stop } catch { } }
                Start-Service -Name $s.name
            }
            $done++
        }
    } catch {
        # Most often: the key belongs to TrustedInstaller (the playbook is applied with its rights). Tried again as SYSTEM below.
        $sysWork.Add([pscustomobject]@{ kind = 'S'; name = $s.name; start = [int]$s.start; running = [bool]$s.running })
        Write-Log "service $($s.name): not allowed for administrators ($($_.Exception.Message)); tried again as SYSTEM"
    }
}

# ---- scheduled tasks ----------------------------------------------------------------------------------------
$allTasks = Get-DomainOSTaskTable
foreach ($t in $state.tasks) {
    if (-not $allowed) { break }
    if ([string]$t.path -notlike '\*') { $skipped++; Write-Log "Skipped task $($t.path): not a task path"; continue }
    $task = Get-DomainOSTask $allTasks $t.path
    if (-not $task) { continue }
    $enabled = $task.State -ne 'Disabled'
    if ($enabled -eq [bool]$t.enabled) { continue }
    if (-not $allowed["T|$($t.path)"]) { $skipped++; Write-Log "Skipped task $($t.path): not one this version of Undo knows; it is not put back"; continue }
    try {
        if ($PSCmdlet.ShouldProcess($t.path, $(if ($t.enabled) { 'enable' } else { 'disable' }))) {
            if ($t.enabled) { $task | Enable-ScheduledTask -ErrorAction Stop | Out-Null } else { $task | Disable-ScheduledTask -ErrorAction Stop | Out-Null }
            $done++
        }
    } catch {
        $sysWork.Add([pscustomobject]@{ kind = 'T'; name = $t.path; enabled = [bool]$t.enabled })
        Write-Log "task $($t.path): not allowed for administrators ($($_.Exception.Message)); tried again as SYSTEM"
    }
}

# ---- what administrators may not change: once more as SYSTEM -------------------------------------------------
# A one-shot scheduled task runs Undo-AsSystem.ps1 (next to this script, in Program Files) as SYSTEM with the list
# of these items; it checks them against the same allow-list, writes a result file and the task is removed again.
if ($sysWork.Count -gt 0 -and -not $WhatIfPreference) {
    $r = Invoke-DomainOSUndoAsSystem $sysWork.ToArray()
    $done += $r.Done; $failed += $r.Failed
}

# ---- hibernation, OneDrive, Store ---------------------------------------------------------------------------
if ($state.hibernate -and -not [bool](Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power').HibernateEnabled) {
    if ($PSCmdlet.ShouldProcess('hibernation', 'switch on')) { & powercfg.exe /hibernate on; if ($LASTEXITCODE -eq 0) { $done++ } else { $failed++; Write-Log 'FAILED hibernation: powercfg could not switch it on' } }
}
if ($state.oneDrive -and -not (Test-Path (Join-Path (Get-DomainOSUserFolder 'LocalApplicationData') 'Microsoft\OneDrive\OneDrive.exe'))) {
    $setup = Join-Path $env:SystemRoot 'System32\OneDriveSetup.exe'
    if ((Test-Path $setup) -and $PSCmdlet.ShouldProcess('OneDrive', 'install again')) { Start-Process $setup; $done++; Write-Log 'OneDrive setup started.' }
}
# Classic right-click menu: the switch key goes away again if it was not there before Domain OS.
$classic = 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
if (($state.classicMenu -eq $false) -and (Test-Path -LiteralPath $classic) -and $PSCmdlet.ShouldProcess('classic right-click menu', 'back to the Windows 11 menu')) {
    try {
        # A parent key that was there before (empty) stays; only the subkey that switches the menu goes.
        $gone = if ($state.classicMenuKey) { Join-Path $classic 'InprocServer32' } else { $classic }
        if (Test-Path -LiteralPath $gone) { Remove-Item -LiteralPath $gone -Recurse -Force -ErrorAction Stop; $done++ }
    } catch { $failed++; Write-Log "FAILED classic menu: $($_.Exception.Message)" }
}

# Removed apps were marked "do not provision again" (apps.yml, Deprovisioned): the marks go, so the Store and feature
# updates can bring the apps back.
$depro = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\Deprovisioned'
$ours = @('clipchamp.clipchamp_yxz26nhyzhsrt', 'Microsoft.BingNews_8wekyb3d8bbwe', 'Microsoft.BingWeather_8wekyb3d8bbwe', 'Microsoft.BingSearch_8wekyb3d8bbwe', 'Microsoft.MicrosoftSolitaireCollection_8wekyb3d8bbwe', 'MSTeams_8wekyb3d8bbwe', 'MicrosoftTeams_8wekyb3d8bbwe', 'Microsoft.Copilot_8wekyb3d8bbwe', 'Microsoft.OutlookForWindows_8wekyb3d8bbwe', 'Microsoft.Windows.DevHome_8wekyb3d8bbwe', 'Microsoft.WindowsFeedbackHub_8wekyb3d8bbwe', 'Microsoft.GetHelp_8wekyb3d8bbwe', 'Microsoft.Getstarted_8wekyb3d8bbwe', 'Microsoft.MicrosoftOfficeHub_8wekyb3d8bbwe', 'Microsoft.PowerAutomateDesktop_8wekyb3d8bbwe', 'Microsoft.Todos_8wekyb3d8bbwe', 'Microsoft.ZuneVideo_8wekyb3d8bbwe', 'Microsoft.549981C3F5F10_8wekyb3d8bbwe', 'Microsoft.WindowsMaps_8wekyb3d8bbwe', 'microsoft.windowscommunicationsapps_8wekyb3d8bbwe', 'MicrosoftCorporationII.MicrosoftFamily_8wekyb3d8bbwe', 'Microsoft.YourPhone_8wekyb3d8bbwe', 'MicrosoftWindows.CrossDevice_cw5n1h2txyewy', 'MicrosoftWindows.Client.WebExperience_cw5n1h2txyewy', 'SpotifyAB.SpotifyMusic_zpdnekdrzrea0', 'Disney.37853FC22B2CE_6rarf9sa4v8jt', '7EE7776C.LinkedInforWindows_w1wdnht996qgy', 'Microsoft.Windows.AIHub_8wekyb3d8bbwe', 'Microsoft.PCManager_8wekyb3d8bbwe', 'Microsoft.MicrosoftPCManager_8wekyb3d8bbwe', 'Microsoft.M365Companions_8wekyb3d8bbwe', 'MicrosoftCorporationII.QuickAssist_8wekyb3d8bbwe',
    'Microsoft.GamingApp_8wekyb3d8bbwe', 'Microsoft.Windows.Photos_8wekyb3d8bbwe', 'Microsoft.WindowsCamera_8wekyb3d8bbwe', 'Microsoft.WindowsSoundRecorder_8wekyb3d8bbwe', 'Microsoft.WindowsAlarms_8wekyb3d8bbwe', 'Microsoft.MicrosoftStickyNotes_8wekyb3d8bbwe')
# Marks that were there before the first install (recorded since 2.5.11) belong to apps the user removed himself: they stay.
foreach ($f in @($ours | Where-Object { @($state.deprovisioned) -notcontains $_ })) {
    $k = Join-Path $depro $f
    if ((Test-Path -LiteralPath $k) -and $PSCmdlet.ShouldProcess($k, 'delete')) {
        try { Remove-Item -LiteralPath $k -Force -ErrorAction Stop; $done++ } catch { $failed++; Write-Log "Could not delete $k ($($_.Exception.Message))" }
    }
}
$nowApps = @(Get-AppxPackage -AllUsers | Select-Object -ExpandProperty Name -Unique)
$missing = @($state.apps | Where-Object { $nowApps -notcontains $_ -and $_ -notmatch '^Microsoft\.(NET|VCLibs|UI\.Xaml|Services\.Store|WindowsAppRuntime)' })
if ($missing -contains 'Microsoft.WindowsStore') {
    if ($PSCmdlet.ShouldProcess('Microsoft Store', 'install again (wsreset -i)')) { Start-Process 'wsreset.exe' -ArgumentList '-i'; Write-Log 'Microsoft Store is being installed again (it takes a few minutes).' }
}

# Runs one of the tools with -Restore; a non-zero exit code counts as a failure.
function Invoke-Restore([string]$script, [string]$what) {
    & $ps -NoProfile -ExecutionPolicy Bypass -File $script -Restore
    if ($LASTEXITCODE -eq 0) { $script:done++; Write-Log "$what put back." } else { $script:failed++; Write-Log "FAILED $what (exit code $LASTEXITCODE, see install.log / power.log)" }
}

# ---- power plan ------------------------------------------------------------------------------------------
$planScript = Join-Path $PSScriptRoot 'Set-PowerPlan.ps1'
if ((Test-Path (Join-Path $undoDir 'power-plan-before.txt')) -and (Test-Path $planScript) -and $PSCmdlet.ShouldProcess('power plan', 'put back the one active before Domain OS')) {
    Invoke-Restore $planScript 'Power plan'
}

# ---- a pending check of removed apps at the next sign-in (Remove-AppLeftovers.ps1) is cancelled ----------------
foreach ($v in 'DomainOS-AppLeftovers', 'DomainOS-AppLeftovers-Max') {
    Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce' -Name $v -ErrorAction SilentlyContinue
}

# ---- taskbar pins (saved by Set-Taskbar.ps1 for this user) -------------------------------------------------
if ((Test-DomainOSFile (Join-Path (Get-DomainOSUserDir 'Taskbar') 'saved.txt')) -and $PSCmdlet.ShouldProcess('taskbar pins', 'put back')) {
    $r = Restore-DomainOSTaskbarPins
    if ($r.error) { $failed++; Write-Log "FAILED taskbar pin order: $($r.error)" } else { $done++; Write-Log $r.text }
}

# ---- wallpapers: desktop and lock screen (saved by Set-Wallpapers.ps1 for this user) ---------------------------
$wpScript = Join-Path $PSScriptRoot 'Set-Wallpapers.ps1'
if ((Test-Path (Join-Path (Get-DomainOSUserDir 'Wallpaper') 'state.json')) -and (Test-Path $wpScript) -and $PSCmdlet.ShouldProcess('wallpapers', 'put back the desktop and lock screen pictures')) {
    Invoke-Restore $wpScript 'Desktop and lock screen pictures'
    $wpRestored = ($LASTEXITCODE -eq 0)
} else { $wpRestored = $true }   # nothing was saved for this account: Set-Wallpapers did not change its look

# ---- what the look of 2.5.8 changed for the whole PC (drive and folder icon, About entry) --------------------------------
# Normally put back by the update to a later version already; this covers an Undo right after one that could not.
$lookScript = Join-Path $PSScriptRoot 'Set-Appearance.ps1'
if ((Test-Path (Join-Path $undoDir 'appearance.json')) -and (Test-Path $lookScript) -and $PSCmdlet.ShouldProcess('the look of 2.5.8', 'put back')) {
    Invoke-Restore $lookScript 'The look of 2.5.8 (icons, About entry)'
}

# ---- the Domain OS pictures (C:\Windows\Web\Wallpaper\Domain OS, since 2.5.3; "Domain OS Light" of 2.5.8) ---------------
# Deleted only when the desktop and the lock screen were put back (above) and this account's desktop does not use a
# picture from there any more; Windows keeps its own copy of the lock screen picture, so nothing turns black.
foreach ($wpDir in (Join-Path $env:SystemRoot 'Web\Wallpaper\Domain OS'), (Join-Path $env:SystemRoot 'Web\Wallpaper\Domain OS Light')) {
    if ((Test-Path -LiteralPath $wpDir) -and $PSCmdlet.ShouldProcess($wpDir, 'delete the Domain OS pictures')) {
        $deskNow = [string](Get-ItemProperty -LiteralPath 'HKCU:\Control Panel\Desktop' -Name 'Wallpaper' -ErrorAction SilentlyContinue).Wallpaper
        $item = Get-Item -LiteralPath $wpDir -Force
        if (-not $wpRestored) { Write-Log "The Domain OS pictures are kept ($wpDir): the desktop or lock screen was not put back (see above)." }
        elseif ($deskNow.StartsWith($wpDir + '\', [StringComparison]::OrdinalIgnoreCase)) { Write-Log "The Domain OS pictures are kept ($wpDir): the desktop still shows one of them. Pick another picture in Settings > Personalization, then delete the folder." }
        elseif ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { Write-Log "The Domain OS pictures folder is a link, it is left alone: $wpDir" }
        else {
            try { Remove-Item -LiteralPath $wpDir -Recurse -Force -ErrorAction Stop; $done++; Write-Log "Domain OS pictures deleted ($wpDir)." }
            catch { Write-Log "The Domain OS pictures could not be deleted now ($($_.Exception.Message)); delete the folder after a restart." }
        }
    }
}

# ---- Start menu pins (saved by Set-StartPins.ps1 for this user) ---------------------------------------------
$startScript = Join-Path $PSScriptRoot 'Set-StartPins.ps1'
if ((Test-Path (Join-Path (Get-DomainOSUserDir 'StartPins') 'saved.txt')) -and (Test-Path $startScript) -and $PSCmdlet.ShouldProcess('Start menu pins', 'put back')) {
    Invoke-Restore $startScript 'Start menu pins'
}

# ---- right-click menu entries (Set-ContextMenu.ps1, since 2.4.15) -------------------------------------------------
$cmScript = Join-Path $PSScriptRoot 'Set-ContextMenu.ps1'
if ((Test-Path (Join-Path $undoDir 'contextmenu.flag')) -and (Test-Path $cmScript) -and $PSCmdlet.ShouldProcess('right-click menu entries', 'remove')) {
    Invoke-Restore $cmScript 'Right-click menu entries'
}

# ---- keep-after-updates task (Set-KeepAfterUpdates.ps1, since 2.4.17) -----------------------------------------------------
$keepScript = Join-Path $PSScriptRoot 'Set-KeepAfterUpdates.ps1'
if ((Test-Path (Join-Path $undoDir 'keep.flag')) -and (Test-Path $keepScript) -and $PSCmdlet.ShouldProcess('keep-after-updates task', 'remove')) {
    Invoke-Restore $keepScript 'Keep after updates task'
}

# ---- weekly upkeep task (Set-Upkeep.ps1, since 2.4.8) -----------------------------------------------------------------
$upScript = Join-Path $PSScriptRoot 'Set-Upkeep.ps1'
if ((Test-Path (Join-Path $undoDir 'upkeep.flag')) -and (Test-Path $upScript) -and $PSCmdlet.ShouldProcess('weekly upkeep task', 'remove')) {
    Invoke-Restore $upScript 'Weekly upkeep task'
}

# ---- device power saving (switched off by Set-DevicePower.ps1, since 2.4.6) ---------------------------------------
$dpScript = Join-Path $PSScriptRoot 'Set-DevicePower.ps1'
if ((Test-Path (Join-Path $undoDir 'devicepower.json')) -and (Test-Path $dpScript) -and $PSCmdlet.ShouldProcess('device power saving', 'put back')) {
    Invoke-Restore $dpScript 'Device power saving'
}

# ---- the name of the Windows drive (changed by Set-DriveLabel.ps1, since 2.4.3) ----------------------------------
$dlScript = Join-Path $PSScriptRoot 'Set-DriveLabel.ps1'
if ((Test-Path (Join-Path $undoDir 'drivelabel.json')) -and (Test-Path $dlScript) -and $PSCmdlet.ShouldProcess('drive label', 'put back')) {
    Invoke-Restore $dlScript 'Name of the Windows drive'
}

# ---- hypervisor launch type (changed by Set-Hypervisor.ps1 only when virtualization was off in firmware) ----
$hvScript = Join-Path $PSScriptRoot 'Set-Hypervisor.ps1'
if ((Test-Path (Join-Path $undoDir 'hypervisorlaunchtype.txt')) -and (Test-Path $hvScript) -and $PSCmdlet.ShouldProcess('hypervisorlaunchtype', 'put back')) {
    Invoke-Restore $hvScript 'Hypervisor launch type'
}

# ---- Toolbox: device changes (interrupt layout, MSI, power saving) go back to what they were --------------------
# Not needed after the Toolbox full reset above, which includes them.
if (-not $toolboxReset -and (Test-Path -LiteralPath $tbExe) -and $PSCmdlet.ShouldProcess('Toolbox device changes', 'revert')) {
    try {
        $p = Start-Process -FilePath $tbExe -ArgumentList '--revert-devices' -PassThru -WindowStyle Hidden -ErrorAction Stop
        if ($p.WaitForExit(60000)) { $done++; Write-Log 'Toolbox: device changes reverted (they apply after the restart).' }
        else { $failed++; Write-Log 'FAILED Toolbox device revert: no answer within 60 s' }
    } catch { $failed++; Write-Log "FAILED Toolbox device revert: $($_.Exception.Message)" }
}

# ---- Domain Dock (since 2.4.9): close it, give back the Windows taskbar and Start menu, remove its autostart --------
$dockExe = Join-Path $env:ProgramFiles 'Domain OS\DomainDock.exe'
if ((Test-Path -LiteralPath $dockExe) -and $PSCmdlet.ShouldProcess('Domain Dock', 'close and give back the Windows taskbar')) {
    try {
        $p = Start-Process -FilePath $dockExe -ArgumentList '--restore' -PassThru -WindowStyle Hidden -ErrorAction Stop
        if (-not $p.WaitForExit(15000)) { Write-Log 'Domain Dock --restore: no answer within 15 s' }
        Get-Process -Name 'DomainDock' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue   # its guard restores too
        foreach ($root in @('HKCU:') + @(Get-ChildItem 'Registry::HKEY_USERS' -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match '^S-1-(5-21|12-1)-[\d-]+$' } | ForEach-Object { "Registry::HKEY_USERS\$($_.PSChildName)" })) {
            Remove-ItemProperty -Path "$root\Software\Microsoft\Windows\CurrentVersion\Run" -Name 'Domain Dock' -ErrorAction SilentlyContinue
        }
        $done++; Write-Log 'Domain Dock closed, the Windows taskbar and Start menu are back, its autostart removed.'
    } catch { $failed++; Write-Log "FAILED Domain Dock: $($_.Exception.Message)" }
}

# ---- "Windows Start menu off completely" (Toolbox, since 2.4.14): the Windows keys back ----------------------------
# Toolbox turns both Windows keys into F24 with Windows' own key remapping (Scancode Map, entries 0xE05B0076 and
# 0xE05C0076) and keeps the value the PC had before under HKLM\SOFTWARE\Domain OS\Toolbox\ScancodeMapBefore.
$kbKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Keyboard Layout'; $tbKey = 'HKLM:\SOFTWARE\Domain OS\Toolbox'
$map = (Get-ItemProperty -LiteralPath $kbKey -Name 'Scancode Map' -ErrorAction SilentlyContinue).'Scancode Map'
$remapOurs = @([uint32]3764060278, [uint32]3764125814)   # 0xE05B0076, 0xE05C0076 (a hex literal would be a negative Int32 in Windows PowerShell)
$entries = @()
if ($map -and $map.Length -ge 16) { $n = [BitConverter]::ToUInt32($map, 8); for ($i = 0; $i -lt $n - 1 -and 12 + $i * 4 + 4 -le $map.Length; $i++) { $entries += [BitConverter]::ToUInt32($map, 12 + $i * 4) } }
if ((@($entries | Where-Object { $remapOurs -contains $_ }).Count -gt 0) -and $PSCmdlet.ShouldProcess('Windows keys', 'remove the Toolbox key remapping (Scancode Map)')) {
    try {
        if ($scancodeBefore -is [byte[]]) { Set-ItemProperty -LiteralPath $kbKey -Name 'Scancode Map' -Value ([byte[]]$scancodeBefore) -Type Binary -ErrorAction Stop }
        else {
            $rest = @($entries | Where-Object { $remapOurs -notcontains $_ })
            if ($rest.Count -eq 0) { Remove-ItemProperty -LiteralPath $kbKey -Name 'Scancode Map' -ErrorAction Stop }
            else {
                $b = New-Object byte[] (12 + ($rest.Count + 1) * 4); [BitConverter]::GetBytes([uint32]($rest.Count + 1)).CopyTo($b, 8)
                for ($i = 0; $i -lt $rest.Count; $i++) { [BitConverter]::GetBytes([uint32]$rest[$i]).CopyTo($b, 12 + $i * 4) }
                Set-ItemProperty -LiteralPath $kbKey -Name 'Scancode Map' -Value $b -Type Binary -ErrorAction Stop
            }
        }
        Remove-ItemProperty -LiteralPath $tbKey -Name 'ScancodeMapBefore' -ErrorAction SilentlyContinue
        $done++; Write-Log 'The Windows keys are back (Toolbox key remapping removed); it applies after the restart.'
    } catch { $failed++; Write-Log "FAILED Windows keys (Scancode Map): $($_.Exception.Message)" }
}

# ---- Domain Net (2.4.12-2.5.2; no longer part of Domain OS since 2.5.3): closed, its driver unloaded, removed ---------
# The same steps as an update (DomainOS-Common.ps1, Remove-DomainOSNet). A file still in use goes at the next restart.
if ($PSCmdlet.ShouldProcess('Domain Net', 'close, unload its driver, remove its task, shortcut and folders (if it is there)')) {
    $netProblems = Remove-DomainOSNet { param($t) Write-Log $t }
    if ($netProblems -gt 0) { Write-Log 'Domain Net: see the WARN lines above (it changes nothing in Windows; delete what is left after the restart).' }
}

# ---- Domain OS Setup: its after-restart task (if the check never ran) and its record --------------------------------
if ($PSCmdlet.ShouldProcess('Domain OS Setup', 'remove its after-restart and build-check tasks and record')) {
    Unregister-ScheduledTask -TaskPath '\Domain OS\' -TaskName 'Domain OS Setup check' -Confirm:$false -ErrorAction SilentlyContinue
    Unregister-ScheduledTask -TaskPath '\Domain OS\' -TaskName 'Domain OS Setup build check' -Confirm:$false -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath 'HKLM:\SOFTWARE\Domain OS\Setup' -Recurse -Force -ErrorAction SilentlyContinue
}

# ---- the Domain OS app (Toolbox): autostart, shortcuts, one-time pages (always since 2.5.3) ------------------------
# Its program file goes with Program Files\Domain OS at the end. The Start menu shortcuts of Undo and Check stay until
# Undo is complete (they are needed to run it again).
if ($PSCmdlet.ShouldProcess('Domain OS app', 'remove its autostart task, desktop and Start menu shortcut, one-time pages')) {
    Get-Process -Name 'DomainScheduler' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Unregister-ScheduledTask -TaskName 'DomainScheduler' -Confirm:$false -ErrorAction SilentlyContinue
    Remove-Item -Force -ErrorAction SilentlyContinue (Join-Path ([Environment]::GetFolderPath('CommonDesktopDirectory')) 'Domain OS Toolbox.lnk')
    Remove-Item -Force -ErrorAction SilentlyContinue (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Domain OS\Domain OS Toolbox.lnk')
    Remove-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce' -Name 'DomainOSGuide' -ErrorAction SilentlyContinue
    Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce' -Name 'DomainOSGuide' -ErrorAction SilentlyContinue
    Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce' -Name 'DomainOSWhatsNew' -ErrorAction SilentlyContinue
    foreach ($t in 'Open the driver guide', "Open What's new") { Unregister-ScheduledTask -TaskPath '\Domain OS\' -TaskName $t -Confirm:$false -ErrorAction SilentlyContinue }
    Write-Log 'Domain OS app: autostart, desktop shortcut and one-time pages removed.'
}

# ---- the record of the chosen options (Tasks\options.yml): gone after a complete undo, as Domain OS is no longer applied
$complete = ($failed -eq 0 -and $skipped -eq 0)
$optKey = 'HKLM:\SOFTWARE\Domain OS\Options'
if ($complete -and (Test-Path -LiteralPath $optKey) -and $PSCmdlet.ShouldProcess('HKLM\SOFTWARE\Domain OS\Options', 'delete (the record of the chosen options)')) {
    try { Remove-Item -LiteralPath $optKey -Recurse -Force -ErrorAction Stop; $done++ } catch { $failed++; $complete = $false; Write-Log "FAILED HKLM\SOFTWARE\Domain OS\Options: $($_.Exception.Message)" }
}

# ---- after a COMPLETE undo: everything else Domain OS put on the PC (since 2.5.3) ------------------------------------
$cleanupTask = 'Domain OS cleanup after Undo'
$foldersGone = @((Join-Path $env:ProgramFiles 'Domain OS'), $DomainOSData, $toolboxData)
if ($complete -and $PSCmdlet.ShouldProcess('Domain OS', 'remove the Start menu folder, the \Domain OS\ tasks, HKLM\SOFTWARE\Domain OS and (after Undo ends) its folders')) {
    Remove-Item -LiteralPath (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Domain OS') -Recurse -Force -ErrorAction SilentlyContinue
    # Every task left under \Domain OS\ is Domain OS' own (Setup check, one-time pages, Domain Net, Dock, upkeep): removed,
    # then the empty task folder.
    foreach ($t in @(Get-ScheduledTask -TaskPath '\Domain OS\' -ErrorAction SilentlyContinue)) { Unregister-ScheduledTask -TaskPath '\Domain OS\' -TaskName $t.TaskName -Confirm:$false -ErrorAction SilentlyContinue }
    try { $svcCom = New-Object -ComObject 'Schedule.Service'; $svcCom.Connect(); $svcCom.GetFolder('\').DeleteFolder('Domain OS', 0) } catch { }
    # Domain OS' own registry key (Options and Setup are gone above; Toolbox removed its part in its reset).
    Remove-Item -LiteralPath 'HKLM:\SOFTWARE\Domain OS' -Recurse -Force -ErrorAction SilentlyContinue
    # This account's marks of the one-time pages (%LOCALAPPDATA%\Domain OS).
    try { Remove-Item -LiteralPath (Join-Path (Get-DomainOSUserFolder 'LocalApplicationData') 'Domain OS') -Recurse -Force -ErrorAction SilentlyContinue } catch { }
    Write-Log 'Start menu folder "Domain OS", the \Domain OS\ scheduled tasks and HKLM\SOFTWARE\Domain OS removed.'
}

Write-Log ("Restored: {0} items. Failed: {1}. Not known to this version and not put back: {2}." -f $done, $failed, $skipped)
if ($missing.Count -gt 0) {
    Write-Log ("Apps that were removed and are not restored automatically ({0}); install the ones you want from the Microsoft Store:" -f $missing.Count)
    $missing | ForEach-Object { Write-Log "   $_" }
}
if ($capLeft) { Write-Log 'Windows components to add back by hand: Settings > System > Optional features > "Add an optional feature" (see above).' }

# Registers (and starts) the one-shot SYSTEM task that deletes the Domain OS folders once this process has ended: Undo
# runs from Program Files\Domain OS and writes its log to ProgramData\Domain OS. What is still in use then is deleted at
# the next start of Windows; the task removes itself when every folder is gone. Its command is fixed text (no file that
# could be changed), the paths are checked again by the task itself, and it deletes nothing when a new install has
# saved a fresh state meanwhile (Undo\state.json). rd /s does not follow links, so nothing outside the folders goes.
function Register-DomainOSCleanup {
    $q = { param($s) "'" + ([string]$s).Replace("'", "''") + "'" }
    $me = Get-Process -Id $PID -ErrorAction SilentlyContinue
    $started = if ($me -and $me.StartTime) { $me.StartTime.ToUniversalTime().Ticks } else { 0 }
    $script = @"
`$ErrorActionPreference = 'SilentlyContinue'
`$p = Get-Process -Id $PID
if (`$p -and `$p.StartTime -and `$p.StartTime.ToUniversalTime().Ticks -eq $started) { `$p.WaitForExit(600000) | Out-Null }
`$dirs = @($((@($foldersGone) | ForEach-Object { & $q $_ }) -join ', '))
if (Test-Path -LiteralPath (Join-Path $(& $q $DomainOSData) 'Undo\state.json')) { Unregister-ScheduledTask -TaskName $(& $q $cleanupTask) -Confirm:`$false; exit 0 }
foreach (`$d in `$dirs) {
    if (-not (Test-Path -LiteralPath `$d)) { continue }
    `$i = Get-Item -LiteralPath `$d -Force
    if (`$i.Attributes -band [IO.FileAttributes]::ReparsePoint) { [IO.Directory]::Delete(`$d); continue }
    & (Join-Path `$env:SystemRoot 'System32\cmd.exe') /d /c rd /s /q `$d 2>&1 | Out-Null
}
if (@(`$dirs | Where-Object { Test-Path -LiteralPath `$_ }).Count -eq 0) { Unregister-ScheduledTask -TaskName $(& $q $cleanupTask) -Confirm:`$false }
"@
    $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($script))
    Unregister-ScheduledTask -TaskName $cleanupTask -Confirm:$false -ErrorAction SilentlyContinue
    $action = New-ScheduledTaskAction -Execute $ps -Argument "-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -EncodedCommand $enc"
    $trigger = New-ScheduledTaskTrigger -AtStartup
    $principal = New-ScheduledTaskPrincipal -UserId 'S-1-5-18' -LogonType ServiceAccount -RunLevel Highest
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 15)
    Register-ScheduledTask -TaskName $cleanupTask -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description 'Domain OS: deletes the Domain OS folders after "Undo Domain OS", then removes itself.' -Force -ErrorAction Stop | Out-Null
    Start-ScheduledTask -TaskName $cleanupTask -ErrorAction SilentlyContinue
}

if (-not $WhatIfPreference) {
    if ($complete) {
        # The saved state is used up: the next version of the playbook saves a fresh one when it is applied.
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        Rename-Item -LiteralPath $file -NewName "state-restored-$stamp.json"
        $orig = Join-Path $undoDir 'state.original.json'
        if (Test-Path -LiteralPath $orig) { Rename-Item -LiteralPath $orig -NewName "state.original-restored-$stamp.json" }
        Remove-Item -LiteralPath (Join-Path $undoDir 'upgrade.json') -Force
        Add-Content -Path (Join-Path $DomainOSData 'history.log') -Value ('{0:yyyy-MM-dd HH:mm:ss}  undone   {1}' -f (Get-Date), (@($state.versions) -join ', ')) -Encoding UTF8
        Write-Log 'Domain OS is undone. Its folders are deleted when this window closes (what is in use, at the next start of Windows):'
        foreach ($d in $foldersGone) { Write-Log "   $d" }
        Write-Log 'Restart the computer to finish. After the restart another version of the playbook can be applied like the first time.'
    } else {
        if ($failed -gt 0) { Write-Log "$failed item(s) could not be put back (see the FAILED lines above). The saved state is KEPT: restart the computer and run Undo Domain OS again." }
        if ($toolboxKept) { Write-Log "Toolbox could not put everything back: close the game if one is running and run Undo Domain OS again. Its backups stay in $toolboxData and the program in `"C:\Program Files\Domain OS`"." }
        if ($skipped -gt 0) { Write-Log "$skipped saved item(s) are not known to this version of Undo (see the Skipped lines above), so they were left as they are. The saved state is KEPT: install the newest Domain OS and run its Undo, or set them by hand from state.json and then delete the folders." }
        Write-Log 'Kept for that: "C:\ProgramData\Domain OS" (the saved original state), "C:\Program Files\Domain OS" (Domain OS Setup, which runs Undo) and Start > Domain OS.'
        # recorded, so Check Domain OS reports an unfinished Undo instead of comparing with the playbook's changes
        Add-Content -Path (Join-Path $DomainOSData 'history.log') -Value ('{0:yyyy-MM-dd HH:mm:ss}  undo-incomplete  {1} failed, {2} skipped' -f (Get-Date), $failed, $skipped) -Encoding UTF8
    }
    # The log goes to the desktop first (the folder it is in may be deleted next). Its last line is the saved original
    # state in one line, for tests\Verify-Undo.ps1.
    $deskLog = $null
    try {
        $deskLog = Join-Path (Get-DomainOSUserFolder 'Desktop') 'Domain OS undo log.txt'
        Copy-Item -LiteralPath $log -Destination $deskLog -Force -ErrorAction Stop
        $origNow = @(Get-ChildItem -LiteralPath $undoDir -Filter 'state.original*.json' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)[0]
        if ($origNow -and (Test-DomainOSFile $origNow.FullName)) {
            $one = (Get-Content -LiteralPath $origNow.FullName -Raw -Encoding UTF8 | ConvertFrom-Json) | ConvertTo-Json -Depth 6 -Compress
            Add-Content -LiteralPath $deskLog -Value @('', '---- saved original state (one line, read by tests\Verify-Undo.ps1) ----', $one) -Encoding UTF8
        }
        Write-Host "The log is on the desktop: $deskLog"
    } catch { $deskLog = $null; Write-Log "The log could not be copied to the desktop ($($_.Exception.Message)); it stays in %ProgramData%\Domain OS\Logs\undo.log" }
    if ($complete) {
        if (-not $deskLog) { Write-Log 'The Domain OS folders are KEPT because the log could not be saved elsewhere: delete them by hand after reading it.' }
        else {
            try { Register-DomainOSCleanup }
            catch { Write-Host "The folders could not be scheduled for deletion ($($_.Exception.Message)): delete them by hand after the restart." }
        }
    } else { Write-Host 'The log is also in %ProgramData%\Domain OS\Logs\undo.log' }
}
Start-Sleep -Seconds 10
if ($complete) { exit 0 } else { exit 1 }
