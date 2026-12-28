<#
  Domain OS — on an update: puts back what earlier versions changed and this install does not.
    1. Services, tasks and values this version no longer touches (the lists in DomainOS-Common.ps1, every released
       version since 1.5.0 and the test builds). A value of $DomainOSDroppedRegistry only while it still holds what
       Domain OS wrote: what the user changed since stays.
    2. (2.5.11) Everything an option had changed that was ticked in an earlier install and is not ticked now: values,
       services, scheduled tasks, hibernation, the power plan, removed Windows components, the marks that keep apps from
       coming back; in the second run the per-user values, the wallpapers and the taskbar pins. Again only while it still
       holds Domain OS's own value. Removed apps, OneDrive, the runtimes and Toolbox are not installed or uninstalled here.
    3. (2.5.11) What the look of 2.5.8 left: drive and folder icon, the About entry, the theme files, the light pictures.
    4. The administrator prompt, without the option uac-no-prompt: only a value Domain OS wrote (see Restore-UacPrompt).
    5. The long DPC thresholds of 2.5.4–2.5.5, only while they hold 50 / 2 (since 2.5.10 also when an install after an
       Undo recorded them as the original).

  main.yml runs it twice, right after the new options were recorded (Tasks\options.yml) and before the first change:
      Restore-Defaults.ps1         TrustedInstaller: HKLM, services, tasks and the machine parts (some services do not let
                                   administrators change their start type)
      Restore-Defaults.ps1 -User   the signed-in user, elevated: HKCU, wallpapers, taskbar
  The original values come from %ProgramData%\Domain OS\Undo\state.json, written before the very first install; an item
  that is not there was never changed on this PC and is skipped, so a fresh install does nothing here. Every item of 1 is
  put back once (Undo\upgrade.json), so a service the user switches off later stays off on the next update. The options of
  earlier installs come from the same file (Save-State.ps1 writes them before options.yml empties the record).

  Exit code: 0 = everything put back or nothing to do; 1 = a service, task or value of the old lists could not be put back
  (FAILED lines in the log): the install stops (main.yml). What belongs to 2 and 3 is only logged ("NOT PUT BACK"; Check
  Domain OS shows it): the saved state is kept, the next install and Undo try again.
  Log: %ProgramData%\Domain OS\Logs\install.log
#>
[CmdletBinding()]
param([switch]$User)

$ErrorActionPreference = 'SilentlyContinue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'DomainOS-Common.ps1')
$data = $DomainOSData
$undoDir = Join-Path $data 'Undo'
$file = Join-Path $undoDir 'state.json'
$tasksDir = Join-Path $here '..\Configuration\Tasks'
$ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
New-Item -ItemType Directory -Force -Path (Join-Path $data 'Logs') | Out-Null
$log = Join-Path $data 'Logs\install.log'
function Write-Log([string]$text) { Add-Content -Path $log -Value ('{0:yyyy-MM-dd HH:mm:ss}  [Defaults] {1}' -f (Get-Date), $text) -Encoding UTF8; Write-Host $text }
function PsPath([string]$p) { $p -replace '^HKLM\\', 'Registry::HKEY_LOCAL_MACHINE\' -replace '^HKCU\\', 'Registry::HKEY_CURRENT_USER\' }

$services = $DomainOSLegacyServices
$tasks = $DomainOSLegacyTasks
# Game Mode is no longer here: since 2.1.0 gaming.yml switches it on explicitly. Putting back the value saved before
# the first install switched it off again on PCs where it had been off then. The wallpaper values of 1.4.0-2.1.0 are
# left to Set-Wallpapers.ps1 and Undo.
$values = @($DomainOSLegacyRegistry | Where-Object { $_[0] -like 'HKLM\*' })

$done = 0; $failed = 0; $left = 0
$kinds = @('String', 'ExpandString', 'DWord', 'QWord', 'MultiString', 'Binary')
$typeKind = @{ 'REG_SZ' = 'String'; 'REG_EXPAND_SZ' = 'ExpandString'; 'REG_DWORD' = 'DWord'; 'REG_QWORD' = 'QWord'; 'REG_MULTI_SZ' = 'MultiString'; 'REG_BINARY' = 'Binary' }

# The value now: @{ exists; kind; text }, text as the task files write data.
function Get-Now([string]$path, [string]$name) {
    $k = Get-Item -LiteralPath (PsPath $path)
    if (-not $k -or -not ($k.GetValueNames() -contains $name)) { return @{ exists = $false; kind = ''; text = '' } }
    $kind = $k.GetValueKind($name).ToString()
    return @{ exists = $true; kind = $kind; text = (ConvertTo-DomainOSDataText $kind $k.GetValue($name, $null, 'DoNotExpandEnvironmentNames')) }
}
# The state entry of a value is put back (throws when Windows refuses).
function Restore-Entry($r) {
    $path = PsPath $r.path
    if ($r.exists) {
        if ($kinds -notcontains $r.kind) { throw "unexpected value type '$($r.kind)'" }
        if (-not (Test-Path -LiteralPath $path)) { New-Item -Path $path -Force -ErrorAction Stop | Out-Null }
        $data = switch ($r.kind) { 'MultiString' { [string[]]@($r.data) } 'Binary' { [byte[]]@($r.data) } 'DWord' { [int]$r.data } 'QWord' { [long]$r.data } default { [string]$r.data } }
        New-ItemProperty -LiteralPath $path -Name $r.name -Value $data -PropertyType $r.kind -Force -ErrorAction Stop | Out-Null
        Write-Log "registry $($r.path)\$($r.name) = $($r.data) (as before Domain OS)"
    } else {
        Remove-ItemProperty -LiteralPath $path -Name $r.name -Force -ErrorAction Stop
        Write-Log "registry $($r.path)\$($r.name) removed (it did not exist before Domain OS)"
    }
    $script:done++
}
# Puts a value back only while it holds one of $ours (data texts) of that kind. Returns $false when it should have and could not.
function Restore-Ours([string]$path, [string]$name, [string]$kind, [string[]]$ours) {
    $r = $state.registry | Where-Object { $_.path -eq $path -and $_.name -eq $name } | Select-Object -First 1
    if (-not $r -or $r.unreadable) { return $true }
    $now = Get-Now $path $name
    if (-not $now.exists -or $now.kind -ne $kind -or $ours -cnotcontains $now.text) { return $true }
    if ($r.exists -and $r.kind -eq $kind -and (ConvertTo-DomainOSDataText $r.kind $r.data) -ceq $now.text) { return $true }   # it had our value before
    try { Restore-Entry $r; return $true } catch { $script:left++; Write-Log "NOT PUT BACK: registry $path\$name ($($_.Exception.Message))"; return $false }
}
# A service's saved start type. $OnlyDisabled: only while it is disabled, as Domain OS left it.
function Restore-Service($s, [switch]$OnlyDisabled) {
    $key = "Registry::HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\$($s.name)"
    $now = (Get-ItemProperty -LiteralPath $key).Start
    if ($null -eq $now -or [int]$now -eq [int]$s.start -or ($OnlyDisabled -and [int]$now -ne 4)) { return '' }
    $why = ''
    try { Set-ItemProperty -LiteralPath $key -Name 'Start' -Value ([int]$s.start) -Type DWord -ErrorAction Stop } catch { $why = $_.Exception.Message }
    if ((Get-ItemProperty -LiteralPath $key).Start -eq [int]$s.start) { $script:done++; Write-Log "service $($s.name): start type $now -> $($s.start)"; return '' }
    return "service $($s.name): start type is still $now, not $($s.start) $why"
}
function Restore-Task($t) {
    $i = $t.path.LastIndexOf('\'); $folder = $t.path.Substring(0, $i + 1); $name = $t.path.Substring($i + 1)
    $task = Get-ScheduledTask -TaskPath $folder -TaskName $name
    if (-not $task -or (($task.State -ne 'Disabled') -eq [bool]$t.enabled)) { return '' }
    $word = if ($t.enabled) { 'enabled' } else { 'disabled' }
    $why = ''
    try { if ($t.enabled) { $task | Enable-ScheduledTask -ErrorAction Stop | Out-Null } else { $task | Disable-ScheduledTask -ErrorAction Stop | Out-Null } } catch { $why = $_.Exception.Message }
    $after = Get-ScheduledTask -TaskPath $folder -TaskName $name
    if ($after -and (($after.State -ne 'Disabled') -eq [bool]$t.enabled)) { $script:done++; Write-Log "task $($t.path): $word"; return '' }
    return "task $($t.path): could not be $word $why"
}
# One of the scripts next to this one with its -Restore; returns $true when it ended well.
function Invoke-Tool([string]$script, [string]$arguments, [string]$what) {
    & $ps -NoProfile -NonInteractive -ExecutionPolicy Bypass -File (Join-Path $here $script) @($arguments.Split(' '))
    if ($LASTEXITCODE -eq 0) { $script:done++; Write-Log "$what put back"; return $true }
    $script:left++; Write-Log "NOT PUT BACK: $what ($script ended with $LASTEXITCODE)"
    return $false
}

# Entries with a third element (the long DPC thresholds of 2.5.4-2.5.5): only a value that holds exactly the DWORD
# Domain OS wrote is touched. It is deleted, unless the saved state holds a DIFFERENT value of the user: that one is
# written back. A saved state that records exactly our DWORD (saved after an Undo while the values were still there,
# 2.5.6-2.5.8) counts as "did not exist". A value the user changed, an absent value or an unreadable saved entry is
# left alone, and a failure is logged without stopping the install.
function Remove-GuardedLeftovers($saved) {
    foreach ($v in @($values | Where-Object { @($_).Count -ge 3 })) {
        $path = PsPath $v[0]
        $now = $null; $kind = ''
        try {
            $k = Get-Item -LiteralPath $path -ErrorAction Stop
            if ($k.GetValueNames() -contains $v[1]) { $now = $k.GetValue($v[1]); $kind = $k.GetValueKind($v[1]).ToString() }
        } catch { }
        if ($null -eq $now) { continue }
        if ($kind -ne 'DWord' -or [int64]$now -ne [int64]$v[2]) { Write-Log "registry $($v[0])\$($v[1]) = $now is not the value Domain OS set ($($v[2])): left alone"; continue }
        $r = @($saved) | Where-Object { $_ -and $_.path -eq $v[0] -and $_.name -eq $v[1] } | Select-Object -First 1
        if ($r -and $r.unreadable) { Write-Log "registry $($v[0])\$($v[1]) = $now left alone: its saved state could not be read"; continue }
        $ours = $false
        if ($r -and $r.exists -and $r.kind -eq 'DWord') { try { $ours = ([int64]$r.data -eq [int64]$v[2]) } catch { } }
        try {
            if ($r -and $r.exists -and -not $ours) {
                if ($kinds -notcontains $r.kind) { throw "unexpected value type '$($r.kind)'" }
                $data = switch ($r.kind) { 'MultiString' { [string[]]@($r.data) } 'Binary' { [byte[]]@($r.data) } 'DWord' { [int]$r.data } 'QWord' { [long]$r.data } default { [string]$r.data } }
                New-ItemProperty -LiteralPath $path -Name $v[1] -Value $data -PropertyType $r.kind -Force -ErrorAction Stop | Out-Null
                $script:done++; Write-Log "registry $($v[0])\$($v[1]) = $($r.data) (the value before Domain OS)"
            } else {
                $why = if (-not $r) { 'not in the saved state' } elseif ($ours) { 'the saved state held Domain OS''s own value, not yours' } else { 'it did not exist before' }
                Remove-ItemProperty -LiteralPath $path -Name $v[1] -Force -ErrorAction Stop
                $script:done++; Write-Log "registry $($v[0])\$($v[1]) = $($v[2]) removed (left by Domain OS 2.5.4-2.5.5; $why)"
            }
        } catch { Write-Log "Could not remove $($v[0])\$($v[1]) (the install goes on): $($_.Exception.Message)" }
    }
}

if (-not (Test-Path $file)) { if (-not $User) { Remove-GuardedLeftovers $null }; Write-Log 'No saved state: nothing was changed by an earlier version'; exit 0 }
if (-not (Test-DomainOSFile $file)) { Write-Log 'The saved state was not written by Domain OS: nothing put back'; exit 0 }
$state = Repair-DomainOSState (Get-Content -Path $file -Raw -Encoding UTF8 | ConvertFrom-Json)
if (-not $state) { Write-Log 'The saved state cannot be read: nothing put back'; exit 0 }

$part = if ($User) { 'user' } else { 'machine' }
$hive = if ($User) { 'HKCU\*' } else { 'HKLM\*' }
$items = @(Get-DomainOSPlaybookItems $tasksDir)
$ticked = Get-DomainOSRecordedOptions
$up = Read-DomainOSUpgrade $undoDir
# The versions applied before this install ("versions" ends with this one).
$earlier = @(@($state.versions) | Where-Object { $_ }) ; if ($earlier.Count) { $earlier = @($earlier | Select-Object -First ($earlier.Count - 1)) }
# Stable numbers go on from the last stable one, so the stable 2.5.1 (14.12.2026) came after the test builds 2.5.2-2.5.11 and
# holds what 2.5.11 held: it counts as 2.5.11 here. A later stable number below 2.5.11 must be added: the stable 2.5.2
# (15.12.2026) holds what the test builds 2.5.12 and 2.5.13 held.
$stableAs = @{ '2.5.1' = '2.5.11'; '2.5.2' = '2.5.13' }
function Get-Order($v) { $n = "$v" -replace '[^\d\.].*$', ''; if ($stableAs.ContainsKey($n)) { $n = $stableAs[$n] }; return [version]$n }
function Test-Older($list, [string]$than) { foreach ($v in $list) { try { if ((Get-Order $v) -lt [version]$than) { return $true } } catch { } } return $false }
function Test-Between($list, [string]$from, [string]$to) {
    foreach ($v in $list) { try { $x = Get-Order $v; if ($x -ge [version]$from -and $x -le [version]$to) { return $true } } catch { } }
    return $false
}
# An older version applied after the last put-back may have set everything again: the "once" marks no longer count.
if (Test-Older @($earlier | Select-Object -Skip $up.seen) '2.5.11') { $up.putBack = @() }
$up.seen = $earlier.Count
function Test-PutBack([string]$id) { return ($up.putBack -contains $id) }
function Set-PutBack([string]$id) { if ($up.putBack -notcontains $id) { $up.putBack += $id } }
function Test-On([string]$opt) {       # does an action with this option run in this install?
    if (-not $opt) { return $true }
    if ($opt.StartsWith('!')) { return ($ticked -notcontains $opt.Substring(1)) }
    return ($ticked -contains $opt)
}
# The task files change this item in this install, whatever is put back here: it is left to them.
function Test-Applied($i) { foreach ($x in $items) { if ($x.kind -eq $i.kind -and $x.path -eq $i.path -and $x.name -eq $i.name -and (Test-On $x.option)) { return $true } } return $false }

# The administrator prompt (ConsentPromptBehaviorAdmin) when the option is not ticked. Domain OS wrote 0 (option ticked; up to
# 2.1.8 ticked by default), 5 (2.1.9-2.2.4) and 3 (2.2.6-2.5.10). Only such a value is replaced: by the original when that was a
# stricter one (1-4), else by Windows' own 5 (Yes / No). It counts as ours only when a version that wrote it was applied here and
# the saved original is another value. Everything else is the user's or a company's: left alone and logged, never weakened.
# PromptOnSecureDesktop was never written by any version, so it is not touched. Returns $false when a write failed.
function Restore-UacPrompt {
    $key = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'; $name = 'ConsentPromptBehaviorAdmin'
    if ($null -eq $ticked -or $ticked -contains 'uac-no-prompt') { return $true }
    $now = Get-Now $key $name
    if (-not $now.exists -or $now.kind -ne 'DWord') { return $true }
    $r = $state.registry | Where-Object { $_.path -eq $key -and $_.name -eq $name } | Select-Object -First 1
    $was = if ($r -and -not $r.unreadable) { if ($r.exists) { ConvertTo-DomainOSDataText $r.kind $r.data } else { 'not set' } } else { $null }   # $null = not known
    $lastTicked = @($up.machine) -contains 'uac-no-prompt'
    $checked = Test-PutBack 'U|uac'      # looked at by an earlier 2.5.11+: a 3 or 5 set since then is the user's
    $ours = $false
    if ($null -ne $was -and $was -ne $now.text) {
        switch ($now.text) {
            '0' { $ours = $lastTicked -or (@($up.machine) -contains '*' -and (Test-Between $earlier '0.0' '2.1.8')) }
            '3' { $ours = -not $checked -and -not $lastTicked -and (Test-Between $earlier '2.2.6' '2.5.10') }
            '5' { $ours = -not $checked -and -not $lastTicked -and (Test-Between $earlier '2.1.9' '2.2.4') -and @('1', '2', '3', '4') -contains $was }
        }
    }
    if (-not $ours) {
        if ($now.text -eq '0') { Write-Log 'Administrator prompt: programs get administrator rights without asking (ConsentPromptBehaviorAdmin = 0). Not known to be set by Domain OS: left as it is' }
        elseif ($now.text -ne '5') { Write-Log "Administrator prompt: ConsentPromptBehaviorAdmin = $($now.text) is stricter than the Windows default and not known to be set by Domain OS: left as it is" }
        return $true
    }
    $to = if (@('1', '2', '3', '4') -contains $was) { [int]$was } else { 5 }
    if ([string]$to -eq $now.text) { return $true }
    try {
        Set-ItemProperty -LiteralPath (PsPath $key) -Name $name -Value $to -Type DWord -ErrorAction Stop
        if ((Get-Now $key $name).text -ne [string]$to) { throw 'the value did not change' }
        $script:done++
        Write-Log "Administrator prompt: ConsentPromptBehaviorAdmin $($now.text) (set by Domain OS) -> $to ($(if ($to -eq 5) { 'Yes / No, the Windows default' } else { 'your own setting from before Domain OS' }))"
        return $true
    } catch { $script:left++; Write-Log "NOT PUT BACK: the administrator prompt, ConsentPromptBehaviorAdmin is still $($now.text) ($($_.Exception.Message))"; return $false }
}

# The per-user values of the saved state belong to the account that made the first install (names saved by versions up to
# 2.1.8 are the computer account: those are used).
if ($User -and $state.user -and $state.user -ne (Get-DomainOSUser).Full -and $state.user -notlike '*$') {
    Write-Log "Per-user settings: the saved state is for $($state.user), this account is $((Get-DomainOSUser).Full): nothing put back"
    exit 0
}

# ---- 1. what this version no longer touches --------------------------------------------------------------------------
if (-not $User) {
    Remove-GuardedLeftovers $state.registry
    foreach ($s in $state.services | Where-Object { -not $_.unreadable -and $null -ne $_.start }) {
        $returned = $DomainOSReturnedServices[[string]$s.name]
        if ($returned) { if (-not (Test-Older $earlier $returned) -or (Test-Applied ([pscustomobject]@{ kind = 'S'; path = ''; name = $s.name }))) { continue } }
        elseif ($DomainOSOptionServices.ContainsKey([string]$s.name)) {
            $was = $DomainOSOptionServices[[string]$s.name]; $returned = $was[1]
            if (-not (Test-Older $earlier $returned) -or (@($up.machine) -notcontains $was[0] -and @($up.machine) -notcontains '*')) { continue }
        }
        elseif ($services -notcontains $s.name) { continue }
        if (Test-PutBack "S|$($s.name)") { continue }
        $bad = Restore-Service $s -OnlyDisabled:([bool]$returned)
        if ($bad) { $failed++; Write-Log "FAILED $bad" } else { Set-PutBack "S|$($s.name)" }
    }
    foreach ($t in $state.tasks | Where-Object { $tasks -contains $_.path }) {
        if (Test-PutBack "T|$($t.path)") { continue }
        $bad = Restore-Task $t
        if ($bad) { $failed++; Write-Log "FAILED $bad" } else { Set-PutBack "T|$($t.path)" }
    }
    foreach ($v in $values) {
        if (@($v).Count -ge 3) { continue }   # guarded entries: Remove-GuardedLeftovers above
        $r = $state.registry | Where-Object { $_.path -eq $v[0] -and $_.name -eq $v[1] } | Select-Object -First 1
        if (-not $r -or $r.unreadable -or (Test-PutBack "R|$($v[0])|$($v[1])")) { continue }
        try {
            # (a value that is not there and was not there before: nothing to remove)
            if ($r.exists -or (Get-Now $v[0] $v[1]).exists) { Restore-Entry $r }
            Set-PutBack "R|$($v[0])|$($v[1])"
        } catch { $failed++; Write-Log "FAILED registry $($r.path)\$($r.name): $($_.Exception.Message)" }
    }
    # Marks "do not provision this app again" of apps that are no longer removed. Versions up to 2.2.x set them; a mark that was
    # there before the first install (recorded since 2.5.11) is the user's own.
    if ((Test-Older $earlier '2.3.0') -and -not (Test-PutBack 'D|kept apps')) {
        foreach ($m in $DomainOSKeptApps) {
            $k = PsPath "$DomainOSDeprovisionedKey\$m"
            if ((Test-Path -LiteralPath $k) -and @($state.deprovisioned) -notcontains $m) { Remove-Item -LiteralPath $k -Force; $done++; Write-Log "app mark removed: $m (kept since 2.3.0)" }
        }
        Set-PutBack 'D|kept apps'
    }
}
if (-not $User -and (Restore-UacPrompt)) { Set-PutBack 'U|uac' }
foreach ($v in @($DomainOSDroppedRegistry | Where-Object { $_[0] -like $hive })) {
    $id = "R|$($v[0])|$($v[1])"
    if (Test-PutBack $id) { continue }
    if (Restore-Ours $v[0] $v[1] $v[2] @($v | Select-Object -Skip 3)) { Set-PutBack $id }
}

# ---- 2. options that were on and are not ticked now -------------------------------------------------------------------
$wasOn = New-Object System.Collections.Generic.List[string]
foreach ($o in @($up.$part)) {
    if ($o -eq '*') { foreach ($x in $items) { if ($x.option -and -not $x.option.StartsWith('!') -and -not $wasOn.Contains($x.option)) { $wasOn.Add($x.option) } } }
    else { foreach ($x in $(if ($DomainOSOptionAlias.ContainsKey($o)) { $DomainOSOptionAlias[$o] } else { $o })) { if (-not $wasOn.Contains($x)) { $wasOn.Add($x) } } }
}
$stillOn = New-Object System.Collections.Generic.List[string]
if ($null -eq $ticked) { Write-Log 'The options of this install are not recorded: nothing of an earlier option is put back'; foreach ($o in $wasOn) { $stillOn.Add($o) } }
else {
    foreach ($o in $ticked) { $stillOn.Add($o) }
    foreach ($opt in @($wasOn | Where-Object { $ticked -notcontains $_ })) {
        $before = $left
        Write-Log "Option '$opt' was on and is not ticked now ($part settings):"
        foreach ($i in @($items | Where-Object { $_.option -eq $opt })) {
            if (Test-Applied $i) { continue }
            if ($i.name -eq 'ConsentPromptBehaviorAdmin') { continue }   # Restore-UacPrompt above
            if ($i.kind -eq 'R' -and $i.path -like $hive) {
                $ours = @($i.data) + @($DomainOSEarlierData["$($i.path)|$($i.name)"] | Where-Object { $_ })
                [void](Restore-Ours $i.path $i.name $typeKind[$i.type] $ours)
            } elseif ($i.kind -eq 'S' -and -not $User -and $i.operation -eq 'change' -and $i.startup -eq 4) {
                $s = $state.services | Where-Object { $_.name -eq $i.name -and -not $_.unreadable -and $null -ne $_.start } | Select-Object -First 1
                if ($s) { $bad = Restore-Service $s -OnlyDisabled; if ($bad) { $left++; Write-Log "NOT PUT BACK: $bad" } }
            } elseif ($i.kind -eq 'T' -and -not $User -and $i.operation -eq 'disable') {
                $t = $state.tasks | Where-Object { $_.path -eq $i.path -and $_.enabled } | Select-Object -First 1
                if ($t) { $bad = Restore-Task $t; if ($bad) { $left++; Write-Log "NOT PUT BACK: $bad" } }
            }
        }
        if (-not $User) {
            foreach ($m in @(Get-DomainOSDeprovisioned $tasksDir | Where-Object { $_.option -eq $opt })) {
                $k = PsPath "$DomainOSDeprovisionedKey\$($m.name)"
                if ((Test-Path -LiteralPath $k) -and @($state.deprovisioned) -notcontains $m.name) {
                    try { Remove-Item -LiteralPath $k -Force -ErrorAction Stop; $done++ } catch { $left++; Write-Log "NOT PUT BACK: app mark $($m.name) ($($_.Exception.Message))" }
                }
            }
            switch ($opt) {
                'hibernate-off' {
                    if ($state.hibernate -and (Get-Now 'HKLM\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled').text -eq '0') {
                        & powercfg.exe /hibernate on
                        if ($LASTEXITCODE -eq 0) { $done++; Write-Log 'hibernation is on again' } else { $left++; Write-Log "NOT PUT BACK: hibernation (powercfg ended with $LASTEXITCODE)" }
                    }
                }
                'power-plan' { if (Test-Path -LiteralPath (Join-Path $undoDir 'power-plan-before.txt')) { [void](Invoke-Tool 'Set-PowerPlan.ps1' '-Restore -KeepOther' 'Power plan') } }
                'cap-no-face' { if (Test-Path -LiteralPath (Join-Path $undoDir 'capabilities.json')) { [void](Invoke-Tool 'Set-Capabilities.ps1' '-Restore -Group Face' 'Windows Hello face') } }
                'cap-no-fax' { if (Test-Path -LiteralPath (Join-Path $undoDir 'capabilities.json')) { [void](Invoke-Tool 'Set-Capabilities.ps1' '-Restore -Group FaxScan' 'Windows Fax and Scan') } }
                { $_ -in 'apps-basic', 'apps-max', 'apps-onedrive' } { Write-Log "Removed apps are not installed again here ($opt): get them from the Microsoft Store" }
                { $_ -in 'install-scheduler', 'install-runtimes' } { Write-Log "Installed programs stay ($opt): Toolbox goes with Undo Domain OS, the runtimes in Settings > Apps" }
            }
        } else {
            switch ($opt) {
                'wallpaper' {
                    # (-KeepOther: a wallpaper the user picked since stays)
                    if (Test-Path -LiteralPath (Join-Path (Get-DomainOSUserDir 'Wallpaper') 'state.json')) { [void](Invoke-Tool 'Set-Wallpapers.ps1' '-Restore -KeepOther' 'Desktop and lock screen pictures') }
                }
                'taskbar-clean' {
                    $r = Restore-DomainOSTaskbarPins -OnlyWhenEmpty
                    if ($r.error) { $left++; Write-Log "NOT PUT BACK: taskbar pins ($($r.error))" } elseif ($r.text) { Write-Log $r.text }
                }
            }
        }
        if ($left -gt $before -or ($opt -eq 'uac-no-prompt' -and -not $User -and -not (Test-PutBack 'U|uac'))) { $stillOn.Add($opt) }
    }
}
$up.$part = @($stillOn | Select-Object -Unique)

# ---- 3. the look of 2.5.8 ------------------------------------------------------------------------------------------------
if (-not $User -and (Test-Path -LiteralPath (Join-Path $undoDir 'appearance.json'))) { [void](Invoke-Tool 'Set-Appearance.ps1' '-Restore' 'The look of 2.5.8 (icons, About entry, theme shortcuts)') }

try { Write-DomainOSUpgrade $undoDir $up } catch { Write-Log "The record for the next update could not be written ($($_.Exception.Message)): what was put back now is checked again then" }
Write-Log "Put back as it was before Domain OS ($part settings): $done$(if ($left) { ", not put back: $left (see above; the next install and Undo try again)" })"
if ($failed -gt 0) { Write-Log "FAILED: $failed item(s) could not be put back (see above): the install stops here"; exit 1 }
exit 0
