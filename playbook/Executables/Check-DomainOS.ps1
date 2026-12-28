<#
  Domain OS - "Check Domain OS": compares this PC with what the playbook set, and (by hand) checks Windows' health.
  READ-ONLY: it never changes a setting, a service, a task, an app or a file of Windows or Domain OS. The only files it
  writes are its own reports (below).

  Modes
    -AfterInstall   the last check of the playbook (main.yml, as the signed-in user, elevated). Checks expected.json
                    (written at build time by tools/gen-expected.py from the task files) against the system, for the
                    options recorded in HKLM\SOFTWARE\Domain OS\Options (Tasks\options.yml), plus the results of the
                    scripts that have one to check (power plan, hibernation, Toolbox autostart). A service, task or app
                    this Windows build does not have = SKIP; a value or state that differs = FAIL. Each FAIL is printed
                    as one line (what, expected, found, task file:line). Report: %ProgramData%\Domain OS\Logs\check.log.
                    Exit code 1 when anything FAILED (the install stops: main.yml handleExitCodes), 0 otherwise.
                    No health checks here (they are slow and not about the playbook).
    (no switch)     Domain OS Setup, the Check tab (Setup unpacks this script for the run). Administrator rights. The same checks, plus: the data
                    folder's protection, the saved state for Undo, Undo's allow-list and tools, a dry run of
                    "Undo Domain OS -WhatIf", the \Domain OS\ scheduled tasks, the Toolbox autostart and version, the
                    installed version, FAILED lines of the last install, Domain OS errors in the event logs, and a
                    "Windows health" section (DISM CheckHealth, sfc /verifyonly, devices with a driver problem, pending
                    restart, Windows Update, disks, unexpected shutdowns, recent errors, free space), leftovers of
                    third-party tweaks, and (since 2.5.11) "Hardware and stability": hardware errors (WHEA), graphics driver
                    errors and resets, the graphics card's PCIe link, Resizable BAR (NVIDIA), memory speed against the
                    kit's rating and memory channels, hardware GPU scheduling, Wi-Fi, a monitor on the built-in graphics,
                    a laptop's power mode, processor slowdowns by firmware and the NVIDIA thermal slowdown counter;
                    since 2.6.0 live dumps, drive errors, debugging modes, USB and Bluetooth dropouts.
                    An ordinary Windows setting (marked "user" in expected.json), the power plan or a removed app that is
                    not as Domain OS set it is INFO here, not FAIL: changing it in Settings is the user's own choice.
                    What cannot be read is reported as "cannot be read", never as a pass.
                    After a complete "Undo Domain OS" (2.5.3+) the Domain OS folders and tools are gone (or their removal
                    is pending until the next start): that is reported as INFO, not as a failure.
                    Report on screen and as a text file on the desktop ("Domain OS check <date>.txt").
    -Quick          (with no mode switch) leaves out the two slow health checks, DISM and sfc.
    -NoPause        does not wait for Enter at the end.
    -Json <file>    also writes every result as JSON to that file (Domain OS Setup shows it after the restart).

  Statuses: PASS (as expected), INFO (for your information), SKIP (not on this PC / not chosen / cannot be decided),
  WARN (worth a look, not a Domain OS failure), FAIL (differs from what Domain OS set, or broken).
  Per-user (HKCU) values are read from the signed-in user's own registry: AME Wizard writes them into every account,
  this check looks at the account that is signed in (when run as SYSTEM, the account at the console).
  Windows PowerShell 5.1 syntax only.
#>
[CmdletBinding()]
param([switch]$AfterInstall, [switch]$Quick, [switch]$NoPause, [string]$Json = '')

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$here = $PSScriptRoot
$common = Join-Path $here 'DomainOS-Common.ps1'
if (-not (Test-Path -LiteralPath $common)) {
    Write-Host 'FAIL  DomainOS-Common.ps1 is missing next to Check-DomainOS.ps1: nothing can be checked. Install Domain OS again with Domain OS Setup to reinstall the tools.'
    if (-not $AfterInstall -and -not $NoPause) { [void](Read-Host 'Press Enter to close') }
    exit 1
}
. $common
if (-not $AfterInstall) {
    # Not elevated: start again as administrator with the same switches.
    if (Start-DomainOSElevated $MyInvocation.MyCommand.Path $PSBoundParameters) { exit 0 }
    Disable-DomainOSQuickEdit
}

# ---- results -------------------------------------------------------------------------------------------------------
$script:Results = New-Object System.Collections.Generic.List[object]
$script:Notes = New-Object System.Collections.Generic.List[string]
# DomainOS-Common.ps1 writes its notes (e.g. "Refused <file>: its owner ...") through Write-Log when it exists.
function Write-Log([string]$text) { $script:Notes.Add($text) }
function Add-Result([string]$Status, [string]$Area, [string]$What, [string]$Expected = '', [string]$Actual = '', [string]$Source = '', [string]$Advice = '') {
    $script:Results.Add([pscustomobject]@{ Status = $Status; Area = $Area; What = $What; Expected = $Expected; Actual = $Actual; Source = $Source; Advice = $Advice })
    if (-not $AfterInstall) {
        # A live line for the slow sections, so the window does not look frozen.
        if ($Status -eq 'FAIL' -or $Status -eq 'WARN') { Write-Host ('  ' + $Status + '  ' + $What) -ForegroundColor $(if ($Status -eq 'FAIL') { 'Red' } else { 'Yellow' }) }
    }
}
function Write-Section([string]$Name) { if (-not $AfterInstall) { Write-Host ''; Write-Host "== $Name" -ForegroundColor Cyan } }

# Runs a program with a time limit and returns its output (read-only programs only).
function Invoke-Tool([string]$File, [string]$Arguments, [int]$TimeoutSec, $Encoding) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $File; $psi.Arguments = $Arguments; $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    if ($Encoding) { $psi.StandardOutputEncoding = $Encoding; $psi.StandardErrorEncoding = $Encoding }
    $p = [System.Diagnostics.Process]::Start($psi)
    $out = $p.StandardOutput.ReadToEndAsync(); $err = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit($TimeoutSec * 1000)) {
        try { $p.Kill() } catch { }
        return [pscustomobject]@{ TimedOut = $true; ExitCode = $null; Output = '' }
    }
    $p.WaitForExit()
    return [pscustomobject]@{ TimedOut = $false; ExitCode = $p.ExitCode; Output = ($out.Result + "`n" + $err.Result) }
}

# Runs a script block in a background job with a time limit: @{ Ok; TimedOut; Data; Error }.
function Invoke-WithTimeout([scriptblock]$Block, [int]$TimeoutSec, [object[]]$Arguments = @()) {
    $job = $null
    try {
        $job = Start-Job -ScriptBlock $Block -ArgumentList $Arguments
        if (-not (Wait-Job -Job $job -Timeout $TimeoutSec)) { Stop-Job -Job $job; return @{ Ok = $false; TimedOut = $true; Data = $null; Error = "no answer within $TimeoutSec s" } }
        $data = Receive-Job -Job $job -ErrorAction Stop
        return @{ Ok = $true; TimedOut = $false; Data = $data; Error = '' }
    } catch { return @{ Ok = $false; TimedOut = $false; Data = $null; Error = $_.Exception.Message }
    } finally { if ($job) { Remove-Job -Job $job -Force -ErrorAction SilentlyContinue } }
}

# ---- where things are -----------------------------------------------------------------------------------------------
# Since 2.5.12 nothing of Domain OS is installed as loose scripts: Domain OS Setup unpacks Check, Undo and their files
# for the run, so the tools are the ones next to this script. Program Files\Domain OS\Setup holds the Setup copy.
$toolsDir = $here
$setupExe = Join-Path $env:ProgramFiles 'Domain OS\Setup\DomainOS-Setup.exe'
$manifestPath = Join-Path $here 'expected.json'
if (-not (Test-Path -LiteralPath $manifestPath)) { $manifestPath = Join-Path $toolsDir 'expected.json' }
$logDir = Join-Path $DomainOSData 'Logs'
$isAdmin = Test-DomainOSAdmin
$build = ''; $ubr = ''; $displayVersion = ''; $edition = ''
try {
    $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $build = [string]$cv.CurrentBuild; $ubr = [string]$cv.UBR; $displayVersion = [string]$cv.DisplayVersion; $edition = [string]$cv.EditionID
} catch { }

# The signed-in user's registry (HKCU): this account, or - when running as SYSTEM - the account at the console.
$script:UserHive = $null; $userHiveName = ''
try {
    $me = [Security.Principal.WindowsIdentity]::GetCurrent()
    if ($me.User.Value -like 'S-1-5-21-*' -or $me.User.Value -like 'S-1-12-1-*') {
        $script:UserHive = [Microsoft.Win32.Registry]::CurrentUser; $userHiveName = $me.Name
    } else {
        $console = (Get-CimInstance -ClassName Win32_ComputerSystem -OperationTimeoutSec 30).UserName
        if ($console) {
            $sid = (New-Object Security.Principal.NTAccount($console)).Translate([Security.Principal.SecurityIdentifier]).Value
            $k = [Microsoft.Win32.Registry]::Users.OpenSubKey($sid, $false)
            if ($k) { $script:UserHive = $k; $userHiveName = $console }
        }
    }
} catch { }
$hklm = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, [Microsoft.Win32.RegistryView]::Registry64)

# history.log: the version applied last, "started" (an install that did not finish) or "undone".
$history = [pscustomobject]@{ State = 'none'; Version = ''; When = '' }
$historyFile = Join-Path $DomainOSData 'history.log'
if (Test-Path -LiteralPath $historyFile) {
    foreach ($l in @(Get-Content -LiteralPath $historyFile -Encoding UTF8 -ErrorAction SilentlyContinue)) {
        $t = @($l -split '\s+' | Where-Object { $_ })
        if ($t.Count -ge 3 -and $t[2] -eq 'applied') { $history = [pscustomobject]@{ State = 'applied'; Version = $(if ($t.Count -ge 4) { $t[3] } else { '' }); When = "$($t[0]) $($t[1])" } }
        elseif ($t.Count -ge 3 -and $t[2] -eq 'started') { $history = [pscustomobject]@{ State = 'started'; Version = $(if ($t.Count -ge 4) { $t[3] } else { '' }); When = "$($t[0]) $($t[1])" } }
        elseif ($t.Count -ge 3 -and $t[2] -eq 'undo-incomplete') { $history = [pscustomobject]@{ State = 'undo-incomplete'; Version = (($t | Select-Object -Skip 3) -join ' '); When = "$($t[0]) $($t[1])" } }
        elseif ($t.Count -ge 3 -and $t[2] -like 'undo*') { $history = [pscustomobject]@{ State = 'undone'; Version = (($t | Select-Object -Skip 3) -join ' '); When = "$($t[0]) $($t[1])" } }
    }
}

# Domain OS is on this PC: applied, or an install that did not finish (its changes are there up to the step that stopped).
$script:OnPc = ($history.State -eq 'applied' -or $history.State -eq 'started')

# Since 2.5.3 a complete Undo removes Domain OS itself: ProgramData\Domain OS and Program Files\Domain OS are deleted
# by the one-shot SYSTEM task "Domain OS cleanup after Undo" (right after Undo, the rest at the next start). Neither a
# missing data folder nor missing tools is a failure then.
$cleanupPending = $false
try { $cleanupPending = [bool](Get-ScheduledTask -TaskPath '\' -TaskName 'Domain OS cleanup after Undo' -ErrorAction Stop) } catch { }

# The recorded options.
$script:OptionsKnown = $false
$script:Selected = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
try {
    $ok = $hklm.OpenSubKey('SOFTWARE\Domain OS\Options', $false)
    if ($ok) {
        try {
            $script:OptionsKnown = $true
            foreach ($n in $ok.GetValueNames()) { if ([string]$ok.GetValue($n) -eq '1') { [void]$script:Selected.Add($n) } }
        } finally { $ok.Close() }
    }
} catch { }

# ---- expected.json ----------------------------------------------------------------------------------------------------
$manifest = $null
try {
    if (-not (Test-Path -LiteralPath $manifestPath)) { throw "expected.json is not there ($manifestPath)" }
    $manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if (-not $manifest.items) { throw 'expected.json holds no items' }
} catch {
    $manifest = $null
    Add-Result 'FAIL' 'Domain OS' 'The list of expected changes (expected.json) cannot be read' '' $_.Exception.Message '' 'Install Domain OS again with Domain OS Setup: it installs the check with its list.'
}

function Get-Source($Item) { if ($Item) { return ('{0}:{1}' -f ([string]$Item.file -replace '/', '\'), $Item.line) } return '' }
function Get-RunItem([string]$Script, [string]$Exe) {
    if (-not $manifest) { return $null }
    foreach ($i in $manifest.items) { if ($i.kind -eq 'run' -and (($Script -and $i.script -eq $Script) -or ($Exe -and $i.exe -eq $Exe))) { return $i } }
    return $null
}

# True / False / $null (cannot be decided: the options are not recorded).
function Test-Option([string]$Opt) {
    if (-not $Opt) { return $true }
    if (-not $script:OptionsKnown) { return $null }
    if ($Opt.StartsWith('!')) { return (-not $script:Selected.Contains($Opt.Substring(1))) }
    return $script:Selected.Contains($Opt)
}
# builds: [] = every build; "26200" exact, "!26200" not, ">=26200" / "<=" / ">" / "<" ranges.
function Test-Builds($List) {
    $list = @($List | Where-Object { $_ })
    if ($list.Count -eq 0 -or -not $build) { return $true }
    $b = [int]$build; $positive = $false; $hit = $false
    foreach ($e in $list) {
        $e = [string]$e
        $neg = $e.StartsWith('!'); if ($neg) { $e = $e.Substring(1) }
        $m = [regex]::Match($e, '^(>=|<=|>|<)?\s*(\d+)$')
        if (-not $m.Success) { continue }
        $n = [int]$m.Groups[2].Value
        $match = switch ($m.Groups[1].Value) { '>=' { $b -ge $n } '<=' { $b -le $n } '>' { $b -gt $n } '<' { $b -lt $n } default { $b -eq $n } }
        if ($neg) { if ($match) { return $false } } else { $positive = $true; if ($match) { $hit = $true } }
    }
    return ((-not $positive) -or $hit)
}

# ---- registry helpers -----------------------------------------------------------------------------------------------
function Get-HiveBase([string]$Hive) { if ($Hive -eq 'HKLM') { return $hklm } return $script:UserHive }
function Read-RegValue($Base, [string]$Sub, [string]$Name) {
    $r = @{ KeyExists = $false; Exists = $false; Kind = ''; Data = $null; Error = '' }
    try {
        $k = $Base.OpenSubKey($Sub, $false)
        if ($k) {
            try {
                $r.KeyExists = $true
                if ($k.GetValueNames() -contains $Name) {
                    $r.Exists = $true
                    $r.Kind = $k.GetValueKind($Name).ToString()
                    $r.Data = $k.GetValue($Name, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
                }
            } finally { $k.Close() }
        }
    } catch { $r.Error = $_.Exception.Message }
    return $r
}
function Test-RegKey($Base, [string]$Sub) {
    try { $k = $Base.OpenSubKey($Sub, $false); if ($k) { $k.Close(); return $true } return $false } catch { return $null }
}
$kindOf = @{ 'REG_SZ' = 'String'; 'REG_EXPAND_SZ' = 'ExpandString'; 'REG_DWORD' = 'DWord'; 'REG_QWORD' = 'QWord'; 'REG_MULTI_SZ' = 'MultiString'; 'REG_BINARY' = 'Binary' }
function Format-RegData([string]$Kind, $Data) {
    switch ($Kind) {
        'DWord' { return [string][BitConverter]::ToUInt32([BitConverter]::GetBytes([int]$Data), 0) }
        'QWord' { return [string][BitConverter]::ToUInt64([BitConverter]::GetBytes([long]$Data), 0) }
        'MultiString' { return ((@($Data) | ForEach-Object { [string]$_ }) -join '\0') }
        'Binary' { return ((@($Data) | ForEach-Object { '{0:X2}' -f [byte]$_ }) -join '') }
        default { return [string]$Data }
    }
}
function Format-Expected($Item) {
    $k = $kindOf[[string]$Item.type]
    if ($k -eq 'MultiString') { return ((@($Item.data) | ForEach-Object { [string]$_ }) -join '\0') }
    if ($null -eq $Item.data) { return '' }
    return [string]$Item.data
}
function Show([string]$Kind, [string]$Text) {
    if ($Kind -eq 'String' -or $Kind -eq 'ExpandString' -or $Kind -eq 'MultiString') { return '"' + $Text + '"' }
    return $Text
}

# How a difference counts. Right after the install everything must be in place. Later an ordinary Windows setting may have
# been changed by the user himself, and nothing tells that apart from a program or an update doing it: INFO, with that said.
$script:Changed = 0
function Get-Bad([string]$Check) {
    if ($Check -eq 'warn') { return 'WARN' }
    if ($Check -eq 'user' -and -not $AfterInstall) { return 'INFO' }
    return 'FAIL'
}
function Add-Difference([string]$Status, [string]$Area, [string]$What, [string]$Expected, [string]$Actual, [string]$Source) {
    if ($Status -eq 'INFO') { $script:Changed++; $Actual += ' (changed since the install)' }
    Add-Result $Status $Area $What $Expected $Actual $Source
}

# ---- the expected state: which actions are in effect, then each one checked ----------------------------------------
function Test-ExpectedState {
    if (-not $manifest) { return }
    $area = 'Expected changes'
    $values = [ordered]@{}; $keys = [ordered]@{}; $services = [ordered]@{}; $tasks = [ordered]@{}; $apps = [ordered]@{}
    $notChosen = 0; $undecided = 0
    foreach ($it in $manifest.items) {
        if ($it.kind -eq 'run') { continue }
        if (-not (Test-Builds $it.builds)) { continue }   # another Windows build's line
        $cond = Test-Option ([string]$it.option)
        if ($cond -eq $false) { $notChosen++; continue }
        $unknown = ($null -eq $cond)
        switch ([string]$it.kind) {
            'registryValue' {
                $id = ('{0}|{1}|{2}' -f $it.hive, ([string]$it.sub).ToLowerInvariant(), ([string]$it.value).ToLowerInvariant())
                $values[$id] = @{ Item = $it; Unknown = $unknown }
                if ($it.operation -eq 'add') {
                    # A value written under a key that an earlier action deleted brings that key back.
                    foreach ($kid in @($keys.Keys)) {
                        $k = $keys[$kid].Item
                        if ($k.operation -eq 'delete' -and $k.hive -eq $it.hive -and (([string]$it.sub).ToLowerInvariant() -eq ([string]$k.sub).ToLowerInvariant() -or ([string]$it.sub).ToLowerInvariant().StartsWith(([string]$k.sub).ToLowerInvariant() + '\'))) { $keys.Remove($kid) }
                    }
                }
            }
            'registryKey' {
                $id = ('{0}|{1}' -f $it.hive, ([string]$it.sub).ToLowerInvariant())
                $keys[$id] = @{ Item = $it; Unknown = $unknown }
                if ($it.operation -eq 'delete') {
                    # Values written earlier under a key deleted later are gone with it.
                    $prefix = ([string]$it.sub).ToLowerInvariant()
                    foreach ($vid in @($values.Keys)) {
                        $v = $values[$vid].Item
                        $vs = ([string]$v.sub).ToLowerInvariant()
                        if ($v.hive -eq $it.hive -and ($vs -eq $prefix -or $vs.StartsWith($prefix + '\'))) { $values.Remove($vid) }
                    }
                }
            }
            'service' {
                $id = ([string]$it.name).ToLowerInvariant()
                if (-not $services.Contains($id)) { $services[$id] = @{ Name = [string]$it.name; Startup = $null; StartupItem = $null; Stopped = $null; StopItem = $null; Delete = $null; Unknown = $false } }
                $s = $services[$id]
                if ($unknown) { $s.Unknown = $true }
                switch ([string]$it.operation) {
                    'change' { if ($null -ne $it.startup) { $s.Startup = [int]$it.startup; $s.StartupItem = $it }; $s.Delete = $null }
                    'stop' { $s.Stopped = $true; $s.StopItem = $it }
                    'start' { $s.Stopped = $false; $s.StopItem = $it }
                    'delete' { $s.Delete = $it }
                }
            }
            'scheduledTask' { $tasks[([string]$it.path).ToLowerInvariant()] = @{ Item = $it; Unknown = $unknown } }
            'appx' { $apps[([string]$it.name).ToLowerInvariant()] = @{ Item = $it; Unknown = $unknown } }
        }
    }

    # Registry values
    foreach ($e in $values.Values) {
        $it = $e.Item; $src = Get-Source $it
        $name = if ([string]$it.value) { [string]$it.value } else { '(Default)' }
        $what = "$($it.path)\$name"
        $bad = Get-Bad ([string]$it.check)
        if ($e.Unknown) { $undecided++; Add-Result 'SKIP' $area $what '' 'the options are not recorded on this PC' $src; continue }
        $base = Get-HiveBase $it.hive
        if (-not $base) { Add-Result 'SKIP' $area $what '' 'no signed-in user registry to read' $src; continue }
        $r = Read-RegValue $base ([string]$it.sub) ([string]$it.value)
        if ($r.Error) { Add-Result 'WARN' $area $what '' "cannot be read: $($r.Error)" $src; continue }
        $kind = $kindOf[[string]$it.type]
        if ($it.operation -eq 'delete') {
            if ($r.Exists) { Add-Difference $bad $area $what 'not there' (Show $r.Kind (Format-RegData $r.Kind $r.Data)) $src }
            else { Add-Result 'PASS' $area $what 'not there' 'not there' $src }
            continue
        }
        $want = Format-Expected $it
        $expText = "$($it.type) " + (Show $kind $want)
        if (-not $r.Exists) { Add-Difference $bad $area $what $expText 'not there' $src; continue }
        $have = Format-RegData $r.Kind $r.Data
        if ($r.Kind -ne $kind) { Add-Difference $bad $area $what $expText ("$($r.Kind) " + (Show $r.Kind $have)) $src; continue }
        if ($have -cne $want) { Add-Difference $bad $area $what $expText (Show $kind $have) $src; continue }
        Add-Result 'PASS' $area $what $expText (Show $kind $have) $src
    }
    # Registry keys
    foreach ($e in $keys.Values) {
        $it = $e.Item; $src = Get-Source $it
        $bad = Get-Bad ([string]$it.check)
        if ($e.Unknown) { $undecided++; Add-Result 'SKIP' $area "$($it.path) (key)" '' 'the options are not recorded on this PC' $src; continue }
        $base = Get-HiveBase $it.hive
        if (-not $base) { Add-Result 'SKIP' $area "$($it.path) (key)" '' 'no signed-in user registry to read' $src; continue }
        $there = Test-RegKey $base ([string]$it.sub)
        if ($null -eq $there) { Add-Result 'WARN' $area "$($it.path) (key)" '' 'cannot be read' $src; continue }
        $want = ($it.operation -eq 'add')
        $wantText = if ($want) { 'there' } else { 'not there' }
        $haveText = if ($there) { 'there' } else { 'not there' }
        if ($there -eq $want) { Add-Result 'PASS' $area "$($it.path) (key)" $wantText $haveText $src } else { Add-Difference $bad $area "$($it.path) (key)" $wantText $haveText $src }
    }
    # Services
    foreach ($s in $services.Values) {
        $what = "service $($s.Name)"
        $src = Get-Source $(if ($s.StartupItem) { $s.StartupItem } elseif ($s.StopItem) { $s.StopItem } else { $s.Delete })
        if ($s.Unknown) { $undecided++; Add-Result 'SKIP' $area $what '' 'the options are not recorded on this PC' $src; continue }
        $key = "SYSTEM\CurrentControlSet\Services\$($s.Name)"
        $there = Test-RegKey $hklm $key
        if ($s.Delete) {
            if ($there) { Add-Result 'FAIL' $area $what 'removed' 'still registered' (Get-Source $s.Delete) } else { Add-Result 'PASS' $area $what 'removed' 'not registered' (Get-Source $s.Delete) }
            continue
        }
        if (-not $there) { Add-Result 'SKIP' $area $what '' 'not on this Windows' $src; continue }
        if ($null -ne $s.Startup) {
            $r = Read-RegValue $hklm $key 'Start'
            $now = if ($r.Exists) { [int]$r.Data } else { $null }
            if ($now -eq $s.Startup) { Add-Result 'PASS' $area "$what start type" "$($s.Startup)" "$now" (Get-Source $s.StartupItem) }
            # [check: warn] in the task file (2.5.7: the per-user service templates, whose Start value some builds refuse to change)
            elseif ($s.StartupItem.check -eq 'warn') { Add-Result 'WARN' $area "$what start type" "$($s.Startup) (0 boot, 1 system, 2 automatic, 3 manual, 4 disabled)" "$now" (Get-Source $s.StartupItem) 'Windows did not let the start type of this per-user service template change; the function stays available. Nothing to do.' }
            # A service an option switched off, and somebody switched on again later: not broken, but worth a look.
            elseif ($s.StartupItem.option -and -not $AfterInstall) { Add-Result 'WARN' $area "$what start type" "$($s.Startup) (0 boot, 1 system, 2 automatic, 3 manual, 4 disabled)" "$now" (Get-Source $s.StartupItem) "The option '$($s.StartupItem.option)' switched it off and it was switched on again since: by you, a program or a Windows update. If it was not you: install Domain OS again with Domain OS Setup." }
            else { Add-Result 'FAIL' $area "$what start type" "$($s.Startup) (0 boot, 1 system, 2 automatic, 3 manual, 4 disabled)" "$now" (Get-Source $s.StartupItem) }
        }
        if ($null -ne $s.Stopped) {
            $status = ''
            try { $status = [string](Get-Service -Name $s.Name -ErrorAction Stop).Status } catch { }
            if (-not $status) { Add-Result 'SKIP' $area "$what running" '' 'state not readable' (Get-Source $s.StopItem) }
            elseif ($s.Stopped -and $status -eq 'Running') {
                # Only a disabled service must stay stopped; any other may be started again by Windows when needed.
                # A service that is already disabled (Start = 4) but still running was started again by a trigger or
                # a dependency during the install (seen with WSearch on 26300.10251): it stops after the restart, so
                # WARN. FAIL only when the Start value itself is not 4 (also reported by the start type line above).
                $st = 'WARN'; $adv = ''
                if ($s.Startup -eq 4) {
                    $r = Read-RegValue $hklm $key 'Start'
                    if ($r.Exists -and [int64]$r.Data -eq 4) { $adv = 'disabled, stops after the restart' } else { $st = 'FAIL' }
                }
                Add-Result $st $area "$what running" 'stopped' $status (Get-Source $s.StopItem) $adv
            } elseif (-not $s.Stopped -and $status -ne 'Running') { Add-Result 'WARN' $area "$what running" 'running' $status (Get-Source $s.StopItem) }
            else { Add-Result 'PASS' $area "$what running" $(if ($s.Stopped) { 'stopped' } else { 'running' }) $status (Get-Source $s.StopItem) }
        }
    }
    # Scheduled tasks (the list of all tasks is read once)
    $taskTable = Get-DomainOSTaskTable
    foreach ($e in $tasks.Values) {
        $it = $e.Item; $src = Get-Source $it; $what = "task $($it.path)"
        if ($e.Unknown) { $undecided++; Add-Result 'SKIP' $area $what '' 'the options are not recorded on this PC' $src; continue }
        $task = Get-DomainOSTask $taskTable ([string]$it.path)
        switch ([string]$it.operation) {
            'delete' { if ($task) { Add-Result 'FAIL' $area $what 'removed' 'still there' $src } else { Add-Result 'PASS' $area $what 'removed' 'not there' $src } }
            'disable' {
                if (-not $task) { Add-Result 'SKIP' $area $what '' 'not on this Windows' $src }
                elseif ([string]$task.State -eq 'Disabled') { Add-Result 'PASS' $area $what 'Disabled' 'Disabled' $src }
                else { Add-Result 'FAIL' $area $what 'Disabled' ([string]$task.State) $src }
            }
            'enable' {
                if (-not $task) { Add-Result 'SKIP' $area $what '' 'not on this Windows' $src }
                elseif ([string]$task.State -ne 'Disabled') { Add-Result 'PASS' $area $what 'enabled' ([string]$task.State) $src }
                else { Add-Result 'FAIL' $area $what 'enabled' 'Disabled' $src }
            }
            default { Add-Result 'SKIP' $area $what '' "operation '$($it.operation)' is not checked" $src }
        }
    }
    # Apps
    if ($apps.Count -gt 0) {
        $all = $null; $prov = $null
        try { $all = @(Get-AppxPackage -AllUsers -ErrorAction Stop) } catch { Add-Result 'WARN' $area 'Installed apps' '' "the list cannot be read: $($_.Exception.Message)" }
        try { $prov = @(Get-AppxProvisionedPackage -Online -ErrorAction Stop) } catch { Add-Result 'WARN' $area 'Apps for new accounts' '' "the list cannot be read: $($_.Exception.Message)" }
        foreach ($e in $apps.Values) {
            $it = $e.Item; $src = Get-Source $it; $pat = [string]$it.name; $what = "app $pat"
            if ($e.Unknown) { $undecided++; Add-Result 'SKIP' $area $what '' 'the options are not recorded on this PC' $src; continue }
            if ($it.operation -ne 'remove') { Add-Result 'SKIP' $area $what '' "operation '$($it.operation)' is not checked" $src; continue }
            if ($null -eq $all) { continue }
            $found = @($all | Where-Object { $_.Name -like $pat -or $_.PackageFamilyName -like $pat })
            $installed = @(); $staged = @(); $system = @()
            foreach ($p in $found) {
                $states = @($p.PackageUserInformation | ForEach-Object { [string]$_.InstallState })
                if ($p.NonRemovable) { $system += $p.PackageFullName }
                elseif ($states.Count -eq 0 -or ($states -contains 'Installed')) { $installed += $p.PackageFullName }
                else { $staged += $p.PackageFullName }
            }
            $provHit = @(); if ($prov) { $provHit = @($prov | Where-Object { $_.DisplayName -like $pat } | ForEach-Object { $_.PackageName }) }
            # Later an app can be there because the user installed it again (Quick Assist from the Store), or because a feature
            # update brought it back.
            if ($installed.Count -gt 0 -and -not $AfterInstall) { Add-Result 'INFO' $area $what 'removed' ('installed again: ' + ($installed -join ', ') + ' (by you, or by a Windows update)') $src }
            elseif ($provHit.Count -gt 0 -and -not $AfterInstall) { Add-Result 'WARN' $area $what 'removed for new accounts' ('provisioned again: ' + ($provHit -join ', ')) $src 'Windows installs it for new accounts; applying the playbook again removes it.' }
            elseif ($installed.Count -gt 0) { Add-Result 'FAIL' $area $what 'removed' ('installed: ' + ($installed -join ', ')) $src }
            elseif ($provHit.Count -gt 0) { Add-Result 'FAIL' $area $what 'removed for new accounts' ('still provisioned: ' + ($provHit -join ', ')) $src }
            elseif ($staged.Count -gt 0) { Add-Result 'WARN' $area $what 'removed' ('staged, not installed for any account: ' + ($staged -join ', ')) $src 'Windows keeps a staged copy; it is removed by the check at the next sign-in or by the next install.' }
            elseif ($system.Count -gt 0) { Add-Result 'SKIP' $area $what 'removed' ('Windows marks it as part of the system: ' + ($system -join ', ')) $src }
            else { Add-Result 'PASS' $area $what 'removed' 'not installed' $src }
        }
    }

    # Results of our scripts that leave a state to check
    $sarea = 'Script results'
    if ($script:OptionsKnown) {
        if ($script:Selected.Contains('power-plan')) {
            $plan = 'beff29ce-3f07-4f91-88d1-8ca5023c6112'
            $r = Invoke-Tool (Join-Path $env:SystemRoot 'System32\powercfg.exe') '/getactivescheme' 30
            if ($r.TimedOut) { Add-Result 'WARN' $sarea 'Active power plan' $plan 'powercfg did not answer' (Get-Source (Get-RunItem 'Set-PowerPlan.ps1')) }
            elseif ($r.Output -match $plan) { Add-Result 'PASS' $sarea 'Active power plan' 'Domain OS' 'Domain OS' (Get-Source (Get-RunItem 'Set-PowerPlan.ps1')) }
            else { Add-Difference (Get-Bad 'user') $sarea 'Active power plan' "Domain OS ($plan)" ($r.Output.Trim() -replace '\s+', ' ') (Get-Source (Get-RunItem 'Set-PowerPlan.ps1')) }
        }
        if ($script:Selected.Contains('hibernate-off')) {
            $r = Read-RegValue $hklm 'SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled'
            $now = if ($r.Exists) { [string]$r.Data } else { 'not there' }
            if ($r.Exists -and [int]$r.Data -eq 0) { Add-Result 'PASS' $sarea 'Hibernation (HibernateEnabled)' '0' $now (Get-Source (Get-RunItem '' 'powercfg.exe')) }
            elseif (-not $r.Exists) { Add-Result 'PASS' $sarea 'Hibernation (HibernateEnabled)' '0' 'not there (no hibernation on this PC)' (Get-Source (Get-RunItem '' 'powercfg.exe')) }
            else { Add-Difference (Get-Bad 'user') $sarea 'Hibernation (HibernateEnabled)' '0' $now (Get-Source (Get-RunItem '' 'powercfg.exe')) }
        }
        # Windows components removed by Set-Capabilities.ps1 (options cap-no-face / cap-no-fax, since 2.5.7). Only WARN: a
        # removal can finish only after the restart, and an error there never stops the install. Read with a time limit.
        $capGroups = @(@('cap-no-face', 'Face', 'Hello.Face.*', 'Windows Hello face'), @('cap-no-fax', 'FaxScan', 'Print.Fax.Scan~*', 'Windows Fax and Scan'))
        $capWanted = @($capGroups | Where-Object { $script:Selected.Contains($_[0]) })
        if ($capWanted.Count -gt 0) {
            $caps = Invoke-WithTimeout { @(Get-WindowsCapability -Online -ErrorAction Stop | Where-Object { [string]$_.State -eq 'Installed' } | ForEach-Object { [string]$_.Name }) } 180
            foreach ($g in $capWanted) {
                $src = ''
                foreach ($i in $manifest.items) { if ($i.kind -eq 'run' -and $i.script -eq 'Set-Capabilities.ps1' -and $i.args -match "-Group $($g[1])\b") { $src = Get-Source $i } }
                $what = "Windows component $($g[3]) ($($g[2]))"
                if (-not $caps.Ok) { Add-Result 'WARN' $sarea $what 'removed' "cannot be read: $($caps.Error)" $src; continue }
                $left = @(@($caps.Data) | Where-Object { [string]$_ -like $g[2] })
                if ($left.Count -gt 0) { Add-Result 'WARN' $sarea $what 'removed' ('installed: ' + ($left -join ', ')) $src 'It may finish only after the restart. If it stays, see install.log ([Capabilities]); remove it in Settings > System > Optional features.' }
                else { Add-Result 'PASS' $sarea $what 'removed' 'not installed' $src }
            }
        }
        if ($script:Selected.Contains('install-scheduler')) {
            $exe = Join-Path $env:ProgramFiles 'Domain OS\DomainScheduler.exe'
            $t = $null; try { $t = Get-ScheduledTask -TaskPath '\' -TaskName 'DomainScheduler' -ErrorAction Stop } catch { }
            $src = Get-Source (Get-RunItem 'Install-DomainOS.ps1')
            foreach ($i in $manifest.items) { if ($i.kind -eq 'run' -and $i.script -eq 'Install-DomainOS.ps1' -and $i.args -match 'Scheduler') { $src = Get-Source $i } }
            if (-not $t) { Add-Result 'FAIL' $sarea 'Toolbox autostart task \DomainScheduler' 'registered' 'not there' $src }
            elseif ([string]$t.Actions[0].Execute -ne $exe) { Add-Result 'FAIL' $sarea 'Toolbox autostart task \DomainScheduler' $exe ([string]$t.Actions[0].Execute) $src }
            elseif (-not (Test-Path -LiteralPath $exe)) { Add-Result 'FAIL' $sarea 'Toolbox program' $exe 'not there' $src }
            else { Add-Result 'PASS' $sarea 'Toolbox autostart task \DomainScheduler' $exe $exe $src }
        }
    }
    if ($script:Changed -gt 0) { Add-Result 'INFO' $area "$($script:Changed) ordinary setting(s) are no longer as Domain OS set them (listed here as INFO)" '' 'changed by you, a program or a Windows update. If it was not you: install Domain OS again with Domain OS Setup' }
    if ($notChosen -gt 0) { Add-Result 'INFO' $area "$notChosen action(s) belong to options that were not chosen (or to another Windows build): not expected" }
    if ($undecided -gt 0) { Add-Result 'WARN' $area "$undecided item(s) depend on options, and the chosen options are not recorded on this PC" '' '' '' 'Installed by a version before the options were recorded: install Domain OS again with Domain OS Setup to check everything.' }
}

# ======================================================================================================================
# The extra checks of the interactive mode
# ======================================================================================================================
function Test-DataFolder {
    $area = 'Domain OS data folder'
    $d = $DomainOSData
    if (-not (Test-Path -LiteralPath $d)) {
        if (-not $script:OnPc) { Add-Result 'INFO' $area $d '' 'not there: Domain OS is not applied on this PC (never, or removed by Undo Domain OS)'; return }
        Add-Result 'FAIL' $area $d 'there' 'not there' '' 'Apply the playbook: it creates the folder with its protection.'; return
    }
    $root = Get-Item -LiteralPath $d -Force
    if (-not $root.PSIsContainer -or ($root.Attributes -band [IO.FileAttributes]::ReparsePoint)) { Add-Result 'FAIL' $area $d 'a folder' 'a link or a file' '' 'Remove it and install Domain OS again with Domain OS Setup.'; return }
    $owner = Get-DomainOSOwner $d
    if ($DomainOSTrustedOwners -contains $owner) { Add-Result 'PASS' $area "$d owner" 'SYSTEM, Administrators or TrustedInstaller' $owner }
    else { Add-Result 'FAIL' $area "$d owner" 'SYSTEM, Administrators or TrustedInstaller' $owner '' 'Install Domain OS again with Domain OS Setup (it repairs the folder), or run Undo Domain OS, which does the same.' }
    $acl = Get-Acl -LiteralPath $d
    if ($acl.AreAccessRulesProtected) { Add-Result 'PASS' $area "$d inheritance" 'off' 'off' } else { Add-Result 'FAIL' $area "$d inheritance" 'off' 'on' '' 'Install Domain OS again with Domain OS Setup: it sets the folder''s own permissions.' }
    $rules = @($acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]))
    foreach ($need in @(@($DomainOSSidSystem, 'FullControl', 'SYSTEM'), @($DomainOSSidAdmins, 'FullControl', 'Administrators'), @($DomainOSSidUsers, 'ReadAndExecute', 'Users'))) {
        $r = @($rules | Where-Object { $_.IdentityReference.Value -eq $need[0] -and $_.AccessControlType -eq 'Allow' -and (([int]$_.FileSystemRights -band [int][System.Security.AccessControl.FileSystemRights]$need[1]) -eq [int][System.Security.AccessControl.FileSystemRights]$need[1]) })
        if ($r.Count -gt 0) { Add-Result 'PASS' $area "$($need[2]): $($need[1])" $need[1] 'set' } else { Add-Result 'FAIL' $area "$($need[2]): $($need[1])" $need[1] 'missing' '' 'Install Domain OS again with Domain OS Setup.' }
    }
    $writers = @($rules | Where-Object { $_.AccessControlType -eq 'Allow' -and ($DomainOSTrustedOwners -notcontains $_.IdentityReference.Value) -and (([long]$_.FileSystemRights -band $DomainOSWriteRights) -ne 0) })
    if ($writers.Count -gt 0) { Add-Result 'FAIL' $area "$d write rights" 'only SYSTEM, Administrators, TrustedInstaller' (($writers | ForEach-Object { $_.IdentityReference.Value + ' ' + $_.FileSystemRights }) -join '; ') '' 'Install Domain OS again with Domain OS Setup: it removes them.' }
    else { Add-Result 'PASS' $area "$d write rights" 'only SYSTEM, Administrators, TrustedInstaller' 'as expected' }
    # Inside: no links, no write rights for other accounts, files of standard accounts are noted (Domain OS ignores them).
    $links = 0; $foreignWrite = 0; $foreignFiles = 0
    $stack = New-Object System.Collections.Stack
    $stack.Push($d)
    while ($stack.Count -gt 0) {
        $dir = $stack.Pop()
        foreach ($c in @(Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue)) {
            if ($c.Attributes -band [IO.FileAttributes]::ReparsePoint) { $links++; Add-Result 'FAIL' $area "link inside the data folder: $($c.FullName)" 'no links' 'a link' '' 'Install Domain OS again with Domain OS Setup: it removes links there.'; continue }
            try {
                $a = Get-Acl -LiteralPath $c.FullName
                $w = @($a.GetAccessRules($true, $false, [Security.Principal.SecurityIdentifier]) | Where-Object { $_.AccessControlType -eq 'Allow' -and ($DomainOSTrustedOwners -notcontains $_.IdentityReference.Value) -and (([long]$_.FileSystemRights -band $DomainOSWriteRights) -ne 0) })
                # The saved wallpaper folder is readable by its own account only; nobody else gets write rights anywhere.
                if ($w.Count -gt 0) { $foreignWrite++; Add-Result 'FAIL' $area "write rights on $($c.FullName)" 'none for other accounts' (($w | ForEach-Object { $_.IdentityReference.Value }) -join ', ') '' 'Install Domain OS again with Domain OS Setup.' }
                $o = $a.GetOwner([Security.Principal.SecurityIdentifier]).Value
                if (-not (Get-DomainOSAdminSids).Contains($o)) { $foreignFiles++; Add-Result 'WARN' $area "$($c.FullName) belongs to $o" 'an administrator account or Windows' $o '' 'Not written by Domain OS, so it is never used. Delete it if you do not know it.' }
            } catch { Add-Result 'WARN' $area "$($c.FullName)" '' "permissions cannot be read: $($_.Exception.Message)" }
            if ($c.PSIsContainer) { $stack.Push($c.FullName) }
        }
    }
    if ($links -eq 0 -and $foreignWrite -eq 0 -and $foreignFiles -eq 0) { Add-Result 'PASS' $area 'Files and folders inside' 'no links, no foreign owners or write rights' 'as expected' }
}

function Test-UndoReadiness {
    $area = 'Undo Domain OS'
    $applied = $script:OnPc
    # Saved state
    $undo = Join-Path $DomainOSData 'Undo'
    foreach ($f in 'state.json', 'state.original.json') {
        $p = Join-Path $undo $f
        if (-not (Test-Path -LiteralPath $p)) {
            if ($applied) { Add-Result 'FAIL' $area "saved state $f" 'there' 'not there' '' 'Without it Undo cannot put Windows back. Install Domain OS again with Domain OS Setup only if you are sure the PC is still as it was before Domain OS; otherwise ask for help.' }
            else { Add-Result 'INFO' $area "saved state $f" '' 'not there (Domain OS is not applied: a new install saves a fresh one)' }
            continue
        }
        if (-not (Test-DomainOSFile $p)) { Add-Result 'FAIL' $area "saved state $f" 'written by Domain OS (trusted owner, not a link)' 'refused (see the notes)' '' 'Undo will not use it. Install Domain OS again with Domain OS Setup: it repairs the folder.'; continue }
        try {
            $s = Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json
            if (-not $s.saved -or -not ($s.PSObject.Properties.Name -contains 'registry')) { throw 'damaged or cut short' }
            Add-Result 'PASS' $area "saved state $f" 'readable' ("saved $($s.saved), $(@($s.registry).Count) values, $(@($s.services).Count) services, $(@($s.tasks).Count) tasks")
        } catch { Add-Result 'FAIL' $area "saved state $f" 'readable' $_.Exception.Message '' 'state.original.json is a second copy of the original: ask for help before deleting anything.' }
    }
    # Domain OS Setup: the copy in Program Files that runs Check, Update and Undo (Start > Domain OS > Domain OS Setup)
    if (-not (Test-Path -LiteralPath $setupExe)) {
        if (-not $applied) { Add-Result 'INFO' $area 'Domain OS Setup' '' "not in $(Split-Path $setupExe) (Domain OS is not applied, or was removed by Undo)" }
        else { Add-Result 'FAIL' $area 'Domain OS Setup' "in $(Split-Path $setupExe)" 'not there' '' 'Run Domain OS Setup again: it puts its copy there before any change.' }
    }
    elseif (-not (Test-DomainOSFile $setupExe)) { Add-Result 'FAIL' $area 'Domain OS Setup' 'trusted owner' 'refused (see the notes)' '' 'Run Domain OS Setup again.' }
    else { Add-Result 'PASS' $area 'Domain OS Setup' 'there, trusted owner' (Get-DomainOSOwner $setupExe) }
    $oldTools = Join-Path $env:ProgramFiles 'Domain OS\Tools'
    if (Test-Path -LiteralPath $oldTools) { Add-Result 'INFO' $area 'Program Files\Domain OS\Tools' '' 'left by a version up to 2.5.11; the next install or update removes it' }
    # Allow-list covers every registry value, service and task of expected.json (the list Undo builds from the task files)
    $allowSet = Get-DomainOSAllowList $toolsDir
    if ($allowSet -and $manifest) {
        $set = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
        foreach ($l in @($allowSet.Keys)) { if ($l) { [void]$set.Add($l) } }
        $missing = New-Object System.Collections.Generic.List[string]; $n = 0
        foreach ($it in $manifest.items) {
            $line = $null
            if ($it.kind -eq 'registryValue' -and [string]$it.value -and [string]$it.path -notlike 'HKLM\SOFTWARE\Domain OS*') { $line = "R|$($it.path)|$($it.value)" }
            elseif ($it.kind -eq 'service') { $line = "S|$($it.name)" }
            elseif ($it.kind -eq 'scheduledTask') { $line = "T|$($it.path)" }
            if ($line) { $n++; if (-not $set.Contains($line)) { $missing.Add("$line ($(Get-Source $it))") } }
        }
        if ($missing.Count -eq 0) { Add-Result 'PASS' $area 'Undo''s allow-list covers every value, service and task of the playbook' "$n items" "$($set.Count) lines" }
        else { Add-Result 'FAIL' $area 'Undo''s allow-list does not cover everything the playbook changes' "$n items" ("missing: " + (($missing | Select-Object -First 10) -join '; ') + $(if ($missing.Count -gt 10) { " and $($missing.Count - 10) more" } else { '' })) '' 'Install Domain OS again with Domain OS Setup: it writes the list from its task files.' }
        $own = @($set | Where-Object { $_ -like 'R|HKLM\SOFTWARE\Domain OS*' })
        if ($own.Count -gt 0) { Add-Result 'FAIL' $area 'Undo''s allow-list lists Domain OS'' own record' 'nothing under HKLM\SOFTWARE\Domain OS' ($own -join '; ') }
    }
    # Dry run of Undo: shows what it would do and changes nothing (-WhatIf).
    $undoScript = Join-Path $toolsDir 'Undo-DomainOS.ps1'
    if (-not $applied) { Add-Result 'SKIP' $area 'Dry run of Undo (-WhatIf)' '' 'Domain OS is not applied: nothing to undo' }
    elseif (-not (Test-Path -LiteralPath $undoScript)) { Add-Result 'SKIP' $area 'Dry run of Undo (-WhatIf)' '' 'Undo-DomainOS.ps1 is not there (reported above)' }
    else {
        if (-not $AfterInstall) { Write-Host '  Dry run of Undo Domain OS (-WhatIf, changes nothing) ...' }
        $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $r = Invoke-Tool $ps "-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$undoScript`" -WhatIf" 240
        if ($r.TimedOut) { Add-Result 'WARN' $area 'Dry run of Undo (-WhatIf)' 'finishes' 'no answer within 4 minutes' '' 'Run Check in Domain OS Setup again; if Undo still gives no answer, send the check report and setup.log.' }
        else {
            $lines = @($r.Output -split "\r?\n")
            # case-sensitive (-cmatch): the summary line "Failed: 0" is not a failure
            $failedLines = @($lines | Where-Object { $_ -cmatch '\bFAILED\b' })
            $would = @($lines | Where-Object { $_ -match '^What if:' -and $_ -notmatch 'Add Content' }).Count
            $unknown = @($lines | Where-Object { $_ -match '^Skipped .*not put back$' })
            $skipped = @($lines | Where-Object { $_ -match '^Skipped ' }).Count - $unknown.Count
            foreach ($l in $unknown) { Add-Result 'WARN' $area 'Undo dry run' 'every saved item is known' $l.Trim() '' 'Undo would keep the saved state and say so. Apply the newest Domain OS: its Undo knows every released version.' }
            foreach ($l in $failedLines) { Add-Result 'FAIL' $area 'Undo dry run' 'no failure' $l.Trim() '' 'Undo would not put this back: run the check again after a restart; if it stays, install Domain OS again with Domain OS Setup (the original state is kept) or ask for help.' }
            if ($r.ExitCode -ne 0 -and $failedLines.Count -eq 0 -and $unknown.Count -eq 0) { Add-Result 'FAIL' $area 'Undo dry run' 'exit code 0' "exit code $($r.ExitCode): $((($lines | Where-Object { $_.Trim() }) | Select-Object -Last 2) -join ' ')" }
            if ($r.ExitCode -eq 0 -and $failedLines.Count -eq 0) { Add-Result 'PASS' $area 'Undo dry run (-WhatIf)' 'no failure' "$would change(s) it would make, $skipped saved item(s) it skips" }
        }
    }
}

function Test-DomainOSTasks {
    $area = 'Domain OS scheduled tasks'
    $usersSid = $DomainOSSidUsers
    $list = @(); $listError = ''
    try { $list = @(Get-ScheduledTask -TaskPath '\Domain OS\' -ErrorAction Stop) } catch { if ([string]$_.CategoryInfo.Category -ne 'ObjectNotFound') { $listError = $_.Exception.Message } }
    if ($listError) { Add-Result 'WARN' $area '\Domain OS\' '' "the tasks cannot be read: $listError" }
    elseif ($list.Count -eq 0) { Add-Result 'INFO' $area '\Domain OS\ holds no task' '' 'the one-time pages (driver guide, What''s new) were shown or expired after 14 days' }
    foreach ($t in $list) {
        $what = "\Domain OS\$($t.TaskName)"
        if ($t.TaskName -eq 'Weekly upkeep' -or $t.TaskName -eq 'Keep after updates') {
            # Set-Upkeep.ps1 / Set-KeepAfterUpdates.ps1: SYSTEM by design (defrag, component cleanup, a Defender scan, HKLM
            # feature overrides need it), cmd.exe, no window.
            $uid = [string]$t.Principal.UserId
            # The account name is localized ('СИСТЕМА' on a Russian Windows): compare the SID.
            $usid = ''
            try { $usid = (New-Object Security.Principal.NTAccount($uid)).Translate([Security.Principal.SecurityIdentifier]).Value } catch { }
            $sys = $uid -eq 'S-1-5-18' -or $usid -eq 'S-1-5-18' -or $uid -eq 'SYSTEM' -or $uid -like '*\SYSTEM'
            if ($sys) { Add-Result 'PASS' $area $what 'SYSTEM (by design)' 'as expected' }
            else { Add-Result 'FAIL' $area $what 'SYSTEM (by design)' "runs for '$uid'" '' 'Install Domain OS again with Domain OS Setup: it registers this task again.' }
            continue
        }
        if ($t.TaskName -eq 'Domain Net') { continue }   # reported below as a Domain Net leftover
        if ($t.TaskName -eq 'Domain OS Setup build check') { Add-Result 'INFO' $area $what '' 'Domain OS Setup: at sign-in compares the Windows build with the one Domain OS was installed on, and after a Windows update offers to install it again'; continue }
        if ($t.TaskName -eq 'Domain OS Setup check') { Add-Result 'INFO' $area $what '' 'Domain OS Setup: opens the check once after the restart, then removes itself'; continue }
        $gid = [string]$t.Principal.GroupId; $gsid = ''
        try { $gsid = (New-Object Security.Principal.NTAccount($gid)).Translate([Security.Principal.SecurityIdentifier]).Value } catch { try { $gsid = (New-Object Security.Principal.SecurityIdentifier($gid)).Value } catch { } }
        $act = $t.Actions[0]
        $problems = @()
        if ($gsid -ne $usersSid) { $problems += "runs for '$gid' instead of the group Users" }
        if ([string]$t.Principal.RunLevel -ne 'Limited') { $problems += "run level $($t.Principal.RunLevel) instead of Limited (normal rights)" }
        if ([string]$act.Execute -notlike '*\conhost.exe' -or ([string]$act.Arguments) -notlike '--headless *') { $problems += "starts '$($act.Execute)' instead of conhost --headless" }
        if ($problems.Count -eq 0) { Add-Result 'PASS' $area $what 'Users, normal rights, conhost --headless' 'as expected' }
        else { Add-Result 'FAIL' $area $what 'Users, normal rights, conhost --headless' ($problems -join '; ') '' 'Install Domain OS again with Domain OS Setup: it registers these tasks again.' }
    }
    # The two tasks Domain OS needs itself: their marks say they were made. Automatic maintenance is off, so without "Weekly
    # upkeep" nothing trims the drives or cleans the component store.
    if ($script:OnPc -and -not $listError) {
        foreach ($p in @(@('upkeep.flag', 'Weekly upkeep', 'Automatic maintenance is off, so drives are not trimmed and the component store is not cleaned.'),
                         @('keep.flag', 'Keep after updates', 'A Windows update can switch Cross Device Resume on again.'))) {
            $flag = Join-Path $DomainOSData "Undo\$($p[0])"
            if (-not (Test-Path -LiteralPath $flag)) { continue }
            $t = @($list | Where-Object { $_.TaskName -eq $p[1] }) | Select-Object -First 1
            if (-not $t) { Add-Result 'WARN' $area "\Domain OS\$($p[1])" 'there' 'not there' '' "$($p[2]) Install Domain OS again with Domain OS Setup: it makes the task again."; continue }
            if ([string]$t.State -eq 'Disabled') { Add-Result 'WARN' $area "\Domain OS\$($p[1])" 'enabled' 'disabled' '' "$($p[2]) Enable it in Task Scheduler > Domain OS."; continue }
            if ($p[1] -ne 'Weekly upkeep') { continue }
            $last = $null
            try { $last = (Get-ScheduledTaskInfo -TaskPath '\Domain OS\' -TaskName $p[1] -ErrorAction Stop).LastRunTime } catch { Add-Result 'WARN' $area 'Weekly upkeep: last run' '' "cannot be read: $($_.Exception.Message)"; continue }
            $old = (Get-Date).AddDays(-30)
            $ran = ($last -and ([datetime]$last).Year -gt 2000)        # Windows answers 1999 for "never"
            if ($ran -and [datetime]$last -ge $old) { Add-Result 'PASS' $area 'Weekly upkeep: last run' 'within 30 days' ([datetime]$last).ToString('yyyy-MM-dd') }
            elseif (-not $ran -and (Get-Item -LiteralPath $flag).LastWriteTime -ge $old) { Add-Result 'INFO' $area 'Weekly upkeep: last run' 'within 30 days' 'not yet (made less than 30 days ago; it needs 10 idle minutes)' }
            else { Add-Result 'WARN' $area 'Weekly upkeep: last run' 'within 30 days' $(if ($ran) { ([datetime]$last).ToString('yyyy-MM-dd') } else { 'never' }) '' 'It runs on Sundays, or later, when the PC is idle for 10 minutes. Start it once: Task Scheduler > Domain OS > Weekly upkeep > Run, and leave the PC alone.' }
        }
    }
    # Domain Net (2.4.12-2.5.2) is no longer part of Domain OS: the install / an update removes it (Remove-DomainOSNet).
    $netLeft = @((Join-Path $env:ProgramFiles 'Domain OS\Net'), (Join-Path $env:ProgramData 'Domain OS\Net'), (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Domain OS\Domain Net.lnk') | Where-Object { Test-Path -LiteralPath $_ })
    if (@($list | Where-Object { $_.TaskName -eq 'Domain Net' }).Count) { $netLeft += '\Domain OS\Domain Net (task)' }
    if (@(Get-Process -Name 'DomainNet', 'domain-net' -ErrorAction SilentlyContinue).Count) { $netLeft += 'a running DomainNet / domain-net process' }
    if ($netLeft.Count) { Add-Result 'WARN' $area 'Domain Net left over' 'not there (removed since 2.5.3)' ($netLeft -join '; ') '' 'Install Domain OS again with Domain OS Setup (an install or update removes Domain Net), or run Undo Domain OS; a file still in use goes after a restart.' }
    else { Add-Result 'PASS' $area 'Domain Net (no longer part of Domain OS)' 'not there' 'not there' }
    foreach ($n in 'Domain OS Undo (SYSTEM, one-shot)', 'Domain OS start Explorer', 'Domain OS Start pins cleanup') {
        $t = $null; try { $t = Get-ScheduledTask -TaskPath '\' -TaskName $n -ErrorAction Stop } catch { }
        if ($t) { Add-Result 'WARN' $area "left-over task \$n" 'not there' 'there' '' 'A one-time helper that should have removed itself: delete it in Task Scheduler.' }
    }
    # Toolbox
    $exe = Join-Path $env:ProgramFiles 'Domain OS\DomainScheduler.exe'
    $chosen = Test-Option 'install-scheduler'
    $t = $null; try { $t = Get-ScheduledTask -TaskPath '\' -TaskName 'DomainScheduler' -ErrorAction Stop } catch { }
    if (Test-Path -LiteralPath $exe) {
        $vi = (Get-Item -LiteralPath $exe).VersionInfo
        Add-Result 'INFO' $area 'Domain OS Toolbox version' '' ("{0} (file {1})" -f $vi.ProductVersion, $vi.FileVersion)
        if ($t) {
            if ([string]$t.Actions[0].Execute -eq $exe) { Add-Result 'PASS' $area 'Toolbox autostart \DomainScheduler' $exe ("$($t.State)") }
            else { Add-Result 'FAIL' $area 'Toolbox autostart \DomainScheduler' $exe ([string]$t.Actions[0].Execute) '' 'Install Domain OS again with Domain OS Setup with the Toolbox option ticked.' }
        } elseif ($chosen -eq $true) { Add-Result 'FAIL' $area 'Toolbox autostart \DomainScheduler' 'registered' 'not there' '' 'Install Domain OS again with Domain OS Setup with the Toolbox option ticked.' }
        else { Add-Result 'INFO' $area 'Toolbox autostart \DomainScheduler' '' 'not registered (the app does not start with Windows)' }
    } elseif ($chosen -eq $true) { Add-Result 'FAIL' $area 'Domain OS Toolbox' $exe 'not there' '' 'Install Domain OS again with Domain OS Setup with the Toolbox option ticked.' }
    else { Add-Result 'INFO' $area 'Domain OS Toolbox' '' 'not installed (option not chosen)' }
}

function Test-InstallRecord {
    $area = 'Installed version and logs'
    if ($manifest) { Add-Result 'INFO' $area 'Domain OS version of this check' '' ([string]$manifest.version) }
    switch ($history.State) {
        'applied' {
            if ($manifest -and $history.Version -eq [string]$manifest.version) { Add-Result 'PASS' $area 'Version applied last (history.log)' ([string]$manifest.version) "$($history.Version), $($history.When)" }
            elseif ($manifest) { Add-Result 'WARN' $area 'Version applied last (history.log)' ([string]$manifest.version) "$($history.Version), $($history.When)" '' 'The check and the applied playbook are different versions: apply the newest playbook again.' }
        }
        'started' { Add-Result 'WARN' $area 'The last install did not finish' 'finished' "$($history.Version), started $($history.When)" '' 'It was stopped or cut off on the way (see the FAILED lines of install.log). Install Domain OS again, or run Undo Domain OS: the state from before is saved.' }
        'undone' { Add-Result 'INFO' $area 'Domain OS was undone' '' "$($history.When): $($history.Version)" }
        'undo-incomplete' { Add-Result 'WARN' $area 'Undo did not finish' 'all items put back' "$($history.When): $($history.Version)" '' 'Restart and run Undo Domain OS again (the saved state is kept); see %ProgramData%\Domain OS\Logs\undo.log. The playbook changes are not compared until Undo has finished or the playbook is applied again.' }
        default {
            if (-not (Test-Path -LiteralPath $DomainOSData)) { Add-Result 'INFO' $area 'Domain OS on this PC' '' 'not there: never applied, or removed by Undo Domain OS' }
            else { Add-Result 'INFO' $area 'history.log' '' 'no install recorded' }
        }
    }
    if ($cleanupPending) { Add-Result 'INFO' $area 'Removal of the Domain OS folders after Undo' '' 'pending: the task "Domain OS cleanup after Undo" deletes them at the next start of Windows, then removes itself' }
    if ($script:OptionsKnown) { Add-Result 'INFO' $area 'Options chosen at the install' '' $(if ($script:Selected.Count) { (@($script:Selected) | Sort-Object) -join ', ' } else { 'none' }) }
    elseif ($script:OnPc) { Add-Result 'WARN' $area 'Options chosen at the install' 'recorded in HKLM\SOFTWARE\Domain OS\Options' 'not recorded' '' 'Installed by an earlier version: install Domain OS again with Domain OS Setup so everything can be checked.' }
    # FAILED lines of the last install (install.log, from the last "[Edition]" line on)
    $log = Join-Path $logDir 'install.log'
    if (Test-Path -LiteralPath $log) {
        $lines = @(Get-Content -LiteralPath $log -Encoding UTF8 -ErrorAction SilentlyContinue)
        $start = 0
        for ($i = $lines.Count - 1; $i -ge 0; $i--) { if ($lines[$i] -match '\[Edition\]') { $start = $i; break } }
        # case-sensitive (-cmatch): the summary line "Failed: 0" is not a failure
        $bad = @($lines[$start..($lines.Count - 1)] | Where-Object { $_ -cmatch '\bFAILED\b' })
        foreach ($l in ($bad | Select-Object -First 20)) { Add-Result 'FAIL' $area 'install.log (last install)' 'no FAILED line' $l.Trim() '' 'The install stopped or a step failed here: fix the cause named in the line and install Domain OS again with Domain OS Setup.' }
        if ($bad.Count -eq 0) { Add-Result 'PASS' $area 'install.log (last install)' 'no FAILED line' 'none' }
        # What an update should have put back (an option no longer ticked, a setting of an earlier version) and could not.
        foreach ($l in @($lines[$start..($lines.Count - 1)] | Where-Object { $_ -cmatch 'NOT PUT BACK:' } | Select-Object -First 20)) { Add-Result 'WARN' $area 'install.log: an earlier setting was not put back' 'put back' $l.Trim() '' 'Nothing is lost, the original is still saved: the next install tries again, and so does Undo.' }
    }
    $rlog = Join-Path $logDir 'runtimes.log'
    if (Test-Path -LiteralPath $rlog) {
        $lines = @(Get-Content -LiteralPath $rlog -Encoding UTF8 -ErrorAction SilentlyContinue)
        $start = 0
        for ($i = $lines.Count - 1; $i -ge 0; $i--) { if ($lines[$i] -match '--- Domain OS runtimes ---') { $start = $i; break } }
        # case-sensitive (-cmatch): the summary line "Failed: 0" is not a failure
        $bad = @($lines[$start..($lines.Count - 1)] | Where-Object { $_ -cmatch '\bFAILED\b' })
        foreach ($l in $bad) { Add-Result 'WARN' $area 'runtimes.log (last run)' 'no FAILED line' $l.Trim() '' 'Run DomainOS-Setup.exe --silent as administrator: it applies the same options again and downloads the runtimes again.' }
    }
    $clog = Join-Path $logDir 'check.log'
    if (Test-Path -LiteralPath $clog) {
        $last = @(Get-Content -LiteralPath $clog -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_ -match '^Result:' } | Select-Object -Last 1)
        if ($last.Count) { Add-Result 'INFO' $area 'Check at the end of the last install (check.log)' '' $last[0] }
    }
    # Errors of Domain OS programs in the event logs (last 24 h): crashes of the Toolbox, PowerShell errors of our scripts.
    try {
        $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Application', 'System'; Level = 1, 2; StartTime = (Get-Date).AddHours(-24) } -MaxEvents 3000 -ErrorAction SilentlyContinue |
            Where-Object { $_.ProviderName -like '*Domain*' -or $_.Message -match 'DomainScheduler|Domain OS' })
        foreach ($e in ($ev | Select-Object -First 10)) { Add-Result 'WARN' $area "Event $($e.ProviderName) $($e.Id) at $($e.TimeCreated)" '' ((([string]$e.Message) -split "`n")[0].Trim()) '' 'An error of a Domain OS program: send this report when you ask for help.' }
        if ($ev.Count -eq 0) { Add-Result 'PASS' $area 'Event logs: errors of Domain OS programs (24 h)' 'none' 'none' }
    } catch { Add-Result 'WARN' $area 'Event logs' '' "cannot be read: $($_.Exception.Message)" }
}

# ---- two facts to know, nothing to compare (2.5.11) ---------------------------------------------------------------------
function Test-Notes {
    $area = 'Good to know'
    # Web results in Start. Domain OS sets the policy; whether the rewritten Windows Search of 26H2 obeys it is not proven, and
    # that Search has a switch of its own (Settings > Privacy & security > Search). Both are shown, neither is judged.
    if ($script:UserHive) {
        $say = { param($r) if ($r.Error) { "cannot be read ($($r.Error))" } elseif ($r.Exists) { [string]$r.Data } else { 'not set' } }
        $pol = & $say (Read-RegValue $script:UserHive 'Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions')
        $new = & $say (Read-RegValue $script:UserHive 'Software\Microsoft\Windows\CurrentVersion\SearchSettings' 'IsWebSuggestionsEnabled')
        Add-Result 'INFO' $area 'Web results in Start search' '' "policy DisableSearchBoxSuggestions = $pol (Domain OS sets 1); Windows' own switch IsWebSuggestionsEnabled = $new (Domain OS does not set it). Not tested yet: whether the new Windows Search of 26H2 obeys the policy. If Start still shows web results, switch them off in Settings > Privacy & security > Search"
    } else { Add-Result 'SKIP' $area 'Web results in Start search' '' 'no signed-in user registry to read' }
    # The administrator prompt without our option: Domain OS leaves what the user or a company set (Restore-Defaults.ps1).
    if ($script:OnPc -and (Test-Option 'uac-no-prompt') -eq $false) {
        $pk = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'; $what = 'Administrator prompt (UAC)'
        $c = Read-RegValue $hklm $pk 'ConsentPromptBehaviorAdmin'; $d = Read-RegValue $hklm $pk 'PromptOnSecureDesktop'
        $v = if ($c.Exists) { [string]$c.Data } else { '5' }
        $dim = if ($d.Exists -and [string]$d.Data -eq '0') { '; the desktop is not dimmed for it (PromptOnSecureDesktop = 0), Windows ships with 1' } else { '' }
        if ($c.Error -or $d.Error) { Add-Result 'SKIP' $area $what '' "cannot be read: $($c.Error)$($d.Error)" }
        elseif ($v -eq '0') { Add-Result 'INFO' $area $what '' "programs get administrator rights without asking (ConsentPromptBehaviorAdmin = 0), although the Domain OS option for that is not chosen: set by you or another program, left as it is. Windows' own Yes / No: Control Panel > User Account Control settings$dim" }
        elseif ($v -eq '5') { Add-Result 'INFO' $area $what '' "Yes / No, the Windows default$dim" }
        else { Add-Result 'INFO' $area $what '' "stricter than the Windows default (ConsentPromptBehaviorAdmin = $v): your own or a company setting, left as it is$dim" }
    }
    # The version Windows is held on and the end of its security updates.
    $wu = 'SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
    $on = Read-RegValue $hklm $wu 'TargetReleaseVersion'; $to = Read-RegValue $hklm $wu 'TargetReleaseVersionInfo'
    if ($on.Exists -and [int64]$on.Data -eq 1 -and [string]$to.Data -eq '26H2') {
        if ((Get-Date) -ge [datetime]'2028-04-01') { Add-Result 'WARN' $area 'Windows is held on 26H2' 'a version with security updates' 'its security updates end in October 2028' '' 'Apply a newer Domain OS (it moves the pin), or untick "Hold Windows on 26H2" in Domain OS Setup and apply.' }
        else { Add-Result 'INFO' $area 'Windows is held on 26H2' '' 'security updates until October 2028' }
    }
}

# ---- Windows health (interactive only; read-only, each with a time limit) -------------------------------------------
# 2.3.2: AME Wizard asks to switch Windows Security off for the install; this tells the user when it is still off.
# Another antivirus registered and on (Security Center) counts as protected. Only reads.
function Test-Defender {
    $how = 'Windows Security > Virus & threat protection > Manage settings: switch it on (or run: start windowsdefender://threatsettings).'
    $other = @()
    try {
        $other = @(Get-CimInstance -Namespace 'root/SecurityCenter2' -ClassName AntiVirusProduct -ErrorAction Stop |
            Where-Object { $_.displayName -notmatch 'Defender' -and (([int64]$_.productState -band 0x1000) -ne 0) })
    } catch { }
    if ($other.Count -gt 0) { Add-Result 'PASS' 'Security' 'An antivirus is on' 'on' ($other[0].displayName + ' (another antivirus, Defender steps aside)'); return }
    $st = $null
    try { $st = Get-MpComputerStatus -ErrorAction Stop } catch { }
    if (-not $st) { Add-Result 'FAIL' 'Security' 'Microsoft Defender' 'on' 'its status cannot be read (the service is not running)' '' $how; return }
    if ($st.AntivirusEnabled -and $st.RealTimeProtectionEnabled) { Add-Result 'PASS' 'Security' 'Microsoft Defender real-time protection' 'on' 'on' }
    else { Add-Result 'FAIL' 'Security' 'Microsoft Defender real-time protection' 'on' 'off' '' ('Domain OS keeps Defender: it was only switched off for the install. ' + $how) }
    if ($st.IsTamperProtected) { Add-Result 'PASS' 'Security' 'Tamper Protection' 'on' 'on' }
    else { Add-Result 'WARN' 'Security' 'Tamper Protection' 'on' 'off' '' $how }
}

# ---- leftovers of third-party tweaks (2.5.1, from the binary research of 26300.10248: DomainOps/docs/ida) --------------
# Read-only: nothing is changed. Every finding is a WARN or INFO with the command that puts the Windows value back.
# Domain OS itself sets none of these values.
function Test-TweakLeftovers {
    $area = 'Third-party tweaks'
    $mm = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
    $r = Read-RegValue $hklm $mm 'NoLazyMode'
    if ($r.Exists -and [int64]$r.Data -ne 0) { Add-Result 'WARN' $area 'MMCSS NoLazyMode' '0 or missing' "$($r.Data)" '' "Harmful: MMCSS stops detecting starved threads and drops its own threads to priority 1-7 every period. Put back: reg delete `"HKLM\$mm`" /v NoLazyMode /f" }
    else { Add-Result 'PASS' $area 'MMCSS NoLazyMode' '0 or missing' $(if ($r.Exists) { "$($r.Data)" } else { 'missing' }) }
    $r = Read-RegValue $hklm $mm 'SystemResponsiveness'
    if ($r.Exists -and [int64]$r.Data -lt 10) { Add-Result 'INFO' $area 'MMCSS SystemResponsiveness' '10-100' "$($r.Data)" '' "Values below 10 are invalid: Windows uses 20 instead, so the tweak does nothing. Put back: reg add `"HKLM\$mm`" /v SystemResponsiveness /t REG_DWORD /d 20 /f" }
    $k = 'SYSTEM\CurrentControlSet\Control\Session Manager\kernel'
    $r = Read-RegValue $hklm $k 'ForceForegroundBoostDecay'
    if ($r.Exists -and [int64]$r.Data -ne 0) { Add-Result 'WARN' $area 'ForceForegroundBoostDecay' '0 or missing' "$($r.Data)" '' "The game in front loses its lasting +2 priority boost. Put back: reg delete `"HKLM\$k`" /v ForceForegroundBoostDecay /f" }
    # long DPC thresholds left by Domain OS 2.5.4-2.5.5 (removed in 2.5.6; the install removes them while they hold 50 / 2)
    foreach ($p in @(@('LongDpcRuntimeThreshold', 50), @('LongDpcQueueThreshold', 2))) {
        $r = Read-RegValue $hklm $k $p[0]
        if ($r.Exists -and [int64]$r.Data -eq $p[1]) { Add-Result 'WARN' $area $p[0] 'missing' "$($r.Data)" '' "Left from Domain OS 2.5.4/2.5.5 (no measured effect, removed in 2.5.6). Put back: reg delete `"HKLM\$k`" /v $($p[0]) /f, then restart" }
    }
    # 2.5.11: more values other tools write, all read by the 26300.10248 kernel or the mouse / keyboard class drivers
    $kt = { param($v) "Put back: reg delete `"HKLM\$k`" /v $v /f, then restart" }
    $r = Read-RegValue $hklm $k 'ThreadDpcEnable'
    if ($r.Exists -and [int64]$r.Data -eq 0) { Add-Result 'WARN' $area 'ThreadDpcEnable' '1 or missing' '0' '' "Driver work that Windows can normally interrupt (threaded DPCs) then runs without a break on top of the thread it stopped, the game's included. $(& $kt 'ThreadDpcEnable')" }
    $r = Read-RegValue $hklm $k 'EnablePerCpuClockTickScheduling'
    if ($r.Exists -and [int64]$r.Data -eq 2) { Add-Result 'WARN' $area 'EnablePerCpuClockTickScheduling' '0, 1 or missing' '2' '' "Switches off the clock tick per processor: more clock interrupts on the game's cores. $(& $kt 'EnablePerCpuClockTickScheduling')" }
    $r = Read-RegValue $hklm $k 'CacheAwareScheduling'
    if ($r.Exists -and ([int64]$r.Data -band 0x10) -ne 0) { Add-Result 'WARN' $area 'CacheAwareScheduling' 'missing (0x2F)' ('0x{0:X}' -f [int64]$r.Data) '' "Bit 0x10 asks Windows to empty a program's memory (working set) when its processors change. $(& $kt 'CacheAwareScheduling')" }
    $r = Read-RegValue $hklm $k 'DisableLowQosTimerResolution'
    if ($r.Exists) { Add-Result 'INFO' $area 'DisableLowQosTimerResolution' 'missing' "$($r.Data) (does nothing for the game in front; the kernel keeps this value in one byte and the registry writes four). $(& $kt 'DisableLowQosTimerResolution')" }
    $r = Read-RegValue $hklm $k 'GlobalTimerResolutionRequests'
    if ($r.Exists -and [int64]$r.Data -eq 1) { Add-Result 'WARN' $area 'GlobalTimerResolutionRequests' 'missing' '1' '' "One program's timer request then counts for the whole PC: more wake-ups, no measured gain (games ask for the timer they need themselves). $(& $kt 'GlobalTimerResolutionRequests')" }
    foreach ($p in @(@('mouclass', 'MouseDataQueueSize', 'mouse'), @('kbdclass', 'KeyboardDataQueueSize', 'keyboard'))) {
        $qk = "SYSTEM\CurrentControlSet\Services\$($p[0])\Parameters"
        $r = Read-RegValue $hklm $qk $p[1]
        if ($r.Exists -and [int64]$r.Data -gt 0 -and [int64]$r.Data -lt 100) { Add-Result 'WARN' $area $p[1] '100 or missing' "$($r.Data)" '' "The queue only fills when the PC is busy: a small one loses $($p[2]) input then and makes nothing faster. Put back: reg delete `"HKLM\$qk`" /v $($p[1]) /f, then restart" }
    }
    # processor security workarounds (KB4073119: FeatureSettingsOverride counts only together with its mask)
    $mmo = 'SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management'
    $fo = Read-RegValue $hklm $mmo 'FeatureSettingsOverride'; $fm = Read-RegValue $hklm $mmo 'FeatureSettingsOverrideMask'
    $fback = "Put back the Windows default: reg delete `"HKLM\$mmo`" /v FeatureSettingsOverride /f and the same for FeatureSettingsOverrideMask, then restart"
    if ($fo.Error -or $fm.Error) { Add-Result 'SKIP' $area 'Processor security workarounds (FeatureSettingsOverride)' '' "cannot be read: $($fo.Error)$($fm.Error)" }
    elseif (-not $fo.Exists -or -not $fm.Exists) { Add-Result 'PASS' $area 'Processor security workarounds (FeatureSettingsOverride)' 'the Windows default' 'the Windows default' }
    elseif (([int64]$fo.Data -band [int64]$fm.Data -band 3) -ne 0) { Add-Result 'WARN' $area 'Processor security workarounds (FeatureSettingsOverride)' 'the Windows default' "switched off ($($fo.Data), mask $($fm.Data))" '' "Another tool switched off protection against Spectre / Meltdown. On current processors that gains next to nothing, and an anti-cheat may object. $fback" }
    else { Add-Result 'INFO' $area 'Processor security workarounds (FeatureSettingsOverride)' 'the Windows default' "set by another tool or an administrator ($($fo.Data), mask $($fm.Data)): other values than the default, some cost speed. Keep them if you set them on purpose. $fback" }
    $r = Read-RegValue $hklm 'SYSTEM\CurrentControlSet\Control\CI\Config' 'VulnerableDriverBlocklistEnable'
    if ($r.Exists -and [int64]$r.Data -eq 0) { Add-Result 'WARN' $area "Windows' list of vulnerable drivers (VulnerableDriverBlocklistEnable)" '1 or missing' '0' '' 'Off: Windows no longer refuses drivers known to be abused (with memory integrity on it uses the list anyway). Neither Domain OS nor Toolbox sets this. Put back: reg add "HKLM\SYSTEM\CurrentControlSet\Control\CI\Config" /v VulnerableDriverBlocklistEnable /t REG_DWORD /d 1 /f, then restart' }
    # power: AC values of the active plan
    $pc = Join-Path $env:SystemRoot 'System32\powercfg.exe'
    foreach ($p in @(@('PERFBOOSTMODE', 'Processor boost mode', @(1, 2), 'On AMD every value other than 1 or 2 turns the CPU boost off in hardware (amdppm.sys).', 'powercfg /setacvalueindex scheme_current sub_processor PERFBOOSTMODE 2'),
                     @('IDLEDISABLE', 'Processor idle disable', @(0), 'Cores never sleep: less power and heat budget for boost on the game cores.', 'powercfg /setacvalueindex scheme_current sub_processor IDLEDISABLE 0'))) {
        $t = Invoke-Tool $pc "/qh scheme_current sub_processor $($p[0])" 20 $null
        # powercfg output is localized: the AC and DC indexes are the last two hex values of the block, in that order
        $hex = [regex]::Matches([string]$t.Output, '0x([0-9a-fA-F]{8})')
        if ($hex.Count -lt 2) { Add-Result 'SKIP' $area "$($p[1]) (plugged in)" '' 'not readable'; continue }
        $v = [Convert]::ToInt32($hex[$hex.Count - 2].Groups[1].Value, 16)
        if ($p[2] -contains $v) { Add-Result 'PASS' $area "$($p[1]) (plugged in)" ($p[2] -join ' or ') "$v" }
        else { Add-Result 'WARN' $area "$($p[1]) (plugged in)" ($p[2] -join ' or ') "$v" '' "$($p[3]) Put back: $($p[4]); powercfg /setactive scheme_current" }
    }
    # memory
    $svc = Get-Service SysMain -ErrorAction SilentlyContinue
    if (-not $svc) { Add-Result 'WARN' $area 'SysMain service' 'Automatic, running' 'not installed' }
    elseif ($svc.StartType -ne 'Automatic' -or $svc.Status -ne 'Running') {
        # Automatic but stopped: a service it depends on (FileInfo) is off, it has not been started since it was put back, or something stops it
        $needs = @($svc.ServicesDependedOn | Where-Object { $_ -and $_.Status -ne 'Running' })
        $txt = "$($svc.StartType), $($svc.Status)"; $adv = 'Without SysMain Windows loses memory compression and launch prefetch, and gains nothing. '
        if ($needs.Count -gt 0) {
            $txt += '; it needs ' + (($needs | ForEach-Object { "$($_.Name) ($($_.StartType), $($_.Status))" }) -join ', ')
            $adv += 'It cannot start without the service named here: another tweak switched that one off. '
            if (@($needs | Where-Object { $_.Name -eq 'FileInfo' }).Count -gt 0) { $adv += 'Put back (as administrator): sc.exe config FileInfo start= boot, then restart.' } else { $adv += 'Put it back to its Windows start type, then restart.' }
        }
        elseif ($svc.StartType -ne 'Automatic') { $adv += 'Put back: services.msc > SysMain > Startup type Automatic > Start.' }
        else { $adv += 'It is set to Automatic but does not run: restart the PC and check again. If it still does not run, another program stops it or it fails: Event Viewer > System, source Service Control Manager, names the error.' }
        Add-Result 'WARN' $area 'SysMain service' 'Automatic, running' $txt '' $adv
    }
    else { Add-Result 'PASS' $area 'SysMain service' 'Automatic, running' 'Automatic, running' }
    try { $mc = (Get-MMAgent -ErrorAction Stop).MemoryCompression
          if ($mc) { Add-Result 'PASS' $area 'Memory compression' 'on' 'on' } else { Add-Result 'WARN' $area 'Memory compression' 'on' 'off' '' 'Compressed pages are far cheaper than the page file on disk. Put back (PowerShell as administrator): Enable-MMAgent -MemoryCompression, then restart' } } catch { }
    $pf = 'SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters'
    $r = Read-RegValue $hklm $pf 'EnablePrefetcher'
    if ($r.Exists -and [int64]$r.Data -ne 3) { Add-Result 'WARN' $area 'EnablePrefetcher' '3 or missing' "$($r.Data)" '' "Launch prefetch is reduced (bit 0 AppLaunch, bit 1 Activity). Put back: reg add `"HKLM\$pf`" /v EnablePrefetcher /t REG_DWORD /d 3 /f" }
    $r = Read-RegValue $hklm $pf 'EnableSuperfetch'
    if ($r.Exists -and ([int64]$r.Data -eq 0 -or [int64]$r.Data -gt 3)) { Add-Result 'WARN' $area 'EnableSuperfetch' '3 or missing' "$($r.Data)" '' "0 turns Superfetch off; above 3 the kernel rejects the whole prefetch block. Put back: reg add `"HKLM\$pf`" /v EnableSuperfetch /t REG_DWORD /d 3 /f" }
    $mmk = 'SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management'
    $r = Read-RegValue $hklm $mmk 'ClearPageFileAtShutdown'
    if ($r.Exists -and [int64]$r.Data -ne 0) { Add-Result 'WARN' $area 'ClearPageFileAtShutdown' '0 or missing' "$($r.Data)" '' "Every shutdown zeroes the page file: slow shutdown and SSD writes, no gaming gain (keep it only if you set it for security). Put back: reg add `"HKLM\$mmk`" /v ClearPageFileAtShutdown /t REG_DWORD /d 0 /f" }
    try {
        $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
        $files = @(Get-CimInstance Win32_PageFileUsage -ErrorAction Stop)
        $max = [int64]((@(Get-CimInstance Win32_PageFileSetting -ErrorAction SilentlyContinue) | Measure-Object -Property MaximumSize -Sum).Sum)
        if (-not $cs.AutomaticManagedPagefile -and $files.Count -eq 0) { Add-Result 'WARN' $area 'Page file' 'present (system managed)' 'none' '' 'Without a page file games can crash when memory runs out and no crash dumps are written. Put back: System properties > Advanced > Performance > Virtual memory > System managed size, then restart' }
        elseif (-not $cs.AutomaticManagedPagefile -and $max -gt 0 -and $max -lt 4096) { Add-Result 'WARN' $area 'Page file' 'system managed, or 4 GB and more' "fixed, at most $max MB" '' 'A small fixed page file can end in "out of memory" while RAM still looks free. Put back: System properties > Advanced > Performance > Virtual memory > System managed size, then restart' }
        else { Add-Result 'PASS' $area 'Page file' 'present' $(if ($cs.AutomaticManagedPagefile) { 'system managed' } else { "$($files.Count) file(s)" }) }
    } catch { Add-Result 'SKIP' $area 'Page file' '' "cannot be read: $($_.Exception.Message)" }
    $cleaners = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^(Intelligent standby list cleaner|ISLC|memreduct)$' } | ForEach-Object { $_.ProcessName } | Sort-Object -Unique)
    $cleaners += @(Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { ($_.Actions | ForEach-Object { "$($_.Execute) $($_.Arguments)" }) -match 'EmptyStandbyList|ISLC|memreduct' } | ForEach-Object { "task $($_.TaskPath)$($_.TaskName)" })
    if ($cleaners.Count) { Add-Result 'WARN' $area 'Memory cleaners' 'none' ($cleaners -join ', ') '' 'Purging the standby list drops the file cache (the game reads it from disk again) and emptying working sets trims the running game. Remove them or turn their auto-clean off.' }
    else { Add-Result 'PASS' $area 'Memory cleaners' 'none' 'none' }
    # network boosters: each one sends the game's traffic through its own driver and its own servers
    try {
        $run = @(Get-CimInstance -ClassName Win32_BaseService -Filter "State='Running'" -OperationTimeoutSec 30 -ErrorAction Stop | ForEach-Object { $_.Name }) + @(Get-Process -ErrorAction Stop | ForEach-Object { $_.ProcessName })
        $boosters = @(foreach ($b in @(@('ExitLag', 'exitlag|^n[df]extlag'), @('GearUP Booster', '^gearup|^gunetfilter'), @('NoPing', '^noping'), @('WTFast', '^wtfast'), @('LagoFast', '^lagofast'), @('Mudfish', '^mud(fish|run|wd)'))) { if (@($run | Where-Object { $_ -match $b[1] }).Count) { $b[0] } })
        if ($boosters.Count -ge 2) { Add-Result 'WARN' $area 'Network boosters running at the same time' 'one at most' ($boosters -join ', ') '' 'Each hooks the network with its own driver and picks its own route: two at once can work against each other. Keep one, close the other and take it out of autostart.' }
        else { Add-Result 'PASS' $area 'Network boosters running at the same time' 'one at most' $(if ($boosters.Count) { $boosters[0] } else { 'none' }) }
    } catch { Add-Result 'SKIP' $area 'Network boosters' '' "cannot be read: $($_.Exception.Message)" }
    # network
    $ifs = 'SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces'
    try {
        $kk = $hklm.OpenSubKey($ifs, $false)
        if ($kk) { foreach ($g in $kk.GetSubKeyNames()) {
            $r = Read-RegValue $hklm "$ifs\$g" 'TcpDelAckTicks'
            if ($r.Exists -and [int64]$r.Data -eq 0) { Add-Result 'INFO' $area "TcpDelAckTicks = 0 ($g)" '1-6 or missing' '0' '' "0 is invalid: tcpip drops both TcpDelAckTicks and TcpAckFrequency for this interface, the tweak does nothing (and TCP does not matter for UDP games). Put back: reg delete `"HKLM\$ifs\$g`" /v TcpDelAckTicks /f" }
        }; $kk.Close() }
    } catch { }
    $r = Read-RegValue $hklm 'SYSTEM\CurrentControlSet\Services\Ndis\Parameters' 'MaxNumRssCpus'
    if ($r.Exists -and [int64]$r.Data -lt 2) { Add-Result 'WARN' $area 'MaxNumRssCpus' '2 or more, or missing' "$($r.Data)" '' 'All network receive work on one core. Put back: reg delete "HKLM\SYSTEM\CurrentControlSet\Services\Ndis\Parameters" /v MaxNumRssCpus /f, then restart' }
    $r = Read-RegValue $hklm 'SYSTEM\CurrentControlSet\Services\AFD\Parameters' 'FastSendDatagramThreshold'
    if ($r.Exists -and [int64]$r.Data -lt 1500) { Add-Result 'WARN' $area 'FastSendDatagramThreshold' 'missing (65536 on this Windows)' "$($r.Data)" '' 'Game packets bigger than this take the slow send path. Put back: reg delete "HKLM\SYSTEM\CurrentControlSet\Services\AFD\Parameters" /v FastSendDatagramThreshold /f, then restart' }
    try { $g = Get-NetOffloadGlobalSetting -ErrorAction Stop
          if ($g.ReceiveSideScaling -ne 'Enabled') { Add-Result 'WARN' $area 'Receive-side scaling (global)' 'Enabled' "$($g.ReceiveSideScaling)" '' 'Put back (PowerShell as administrator): Set-NetOffloadGlobalSetting -ReceiveSideScaling Enabled' } } catch { }
    # boot timer tweaks and TRIM
    $t = Invoke-Tool (Join-Path $env:SystemRoot 'System32\bcdedit.exe') '/enum {current}' 20 $null
    $bad = @('useplatformclock', 'useplatformtick', 'disabledynamictick', 'tscsyncpolicy') | Where-Object { [string]$t.Output -match "(?im)^\s*$_\s" }
    if ($bad) { Add-Result 'WARN' $area 'Boot timer tweaks (bcdedit)' 'none' ($bad -join ', ') '' ("useplatformclock forces the slow HPET clock (about 1 us per read instead of tens of ns). Put back (as administrator): " + (($bad | ForEach-Object { "bcdedit /deletevalue $_" }) -join '; ') + ', then restart') }
    elseif ($t.Output) { Add-Result 'PASS' $area 'Boot timer tweaks (bcdedit)' 'none' 'none' }
    $t = Invoke-Tool (Join-Path $env:SystemRoot 'System32\fsutil.exe') 'behavior query DisableDeleteNotify' 20 $null
    if ([string]$t.Output -match 'NTFS DisableDeleteNotify\s*=\s*1') { Add-Result 'WARN' $area 'SSD TRIM (NTFS)' 'on (DisableDeleteNotify = 0)' 'off' '' 'Without TRIM the SSD slows down over time and the weekly retrim does nothing. Put back (as administrator): fsutil behavior set DisableDeleteNotify NTFS 0' }
    # NVIDIA driver age (the 24H2+ regression of older drivers)
    try { foreach ($v in @(Get-CimInstance Win32_VideoController -ErrorAction Stop | Where-Object { $_.Name -match 'NVIDIA' })) {
        $d = ($v.DriverVersion -replace '\.', ''); if ($d.Length -ge 5) { $nv = [double]('{0}.{1}' -f $d.Substring($d.Length - 5, 3), $d.Substring($d.Length - 2))
            if ($nv -lt 581.94) { Add-Result 'INFO' $area "NVIDIA driver $nv" '581.94 or newer' "$nv" '' 'Older drivers lose FPS in some games on 24H2 and newer. Update from nvidia.com.' } } } } catch { }
}

# Events of a log: "no events" is an empty list, anything else that goes wrong is an error (never taken for "none").
function Get-Events([hashtable]$Filter, [int]$Max = 0) {
    try {
        if ($Max -gt 0) { return @(Get-WinEvent -FilterHashtable $Filter -MaxEvents $Max -ErrorAction Stop) }
        return @(Get-WinEvent -FilterHashtable $Filter -ErrorAction Stop)
    }
    catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { return @() }; throw }
}
function Get-EventField($Event, [string]$Name) {
    foreach ($d in @(([xml]$Event.ToXml()).Event.EventData.Data)) { if ($d.Name -eq $Name) { return $d.'#text' } }
    return $null
}
# The same as a number: Windows writes 41, 0x29 or true. Not there or something else = 0.
function Get-EventNumber($Event, [string]$Name) {
    $v = ([string](Get-EventField $Event $Name)).Trim()
    if ($v -match '^0x[0-9a-fA-F]{1,16}$') { return [Convert]::ToUInt64($v.Substring(2), 16) }
    if ($v -eq 'true') { return [uint64]1 }
    if ($v -match '^\d{1,19}$') { return [uint64]$v }
    return [uint64]0
}
# All texts of an event, in order (named or not).
function Get-EventTexts($Event) {
    return @(@(([xml]$Event.ToXml()).Event.EventData.Data) | ForEach-Object { if ($_ -is [string]) { $_ } elseif ($_) { [string]$_.'#text' } } | Where-Object { $_ })
}

# What the PC was doing when it stopped without a shutdown, from Kernel-Power 41 (its fields as the 26300 kernel writes them).
function Get-DomainOSStopKind($Event, [bool]$Watchdog) {
    if ($Watchdog) { return 'reset by the hardware watchdog' }
    if ((Get-EventNumber $Event 'BootAppStatus') -ne 0) { return 'resume from hibernation or Fast Startup failed' }
    switch ([int](Get-EventNumber $Event 'SleepInProgress')) {
        4 { return 'while asleep, going to sleep or waking up' }
        5 { return 'during hibernation' }
        6 { return 'during a Fast Startup shutdown or start' }
    }
    if ((Get-EventNumber $Event 'ConnectedStandbyInProgress') -ne 0) { return 'in Modern Standby' }
    if ((Get-EventNumber $Event 'LongPowerButtonPressDetected') -ne 0) { return 'power button held' }
    return 'while running: power loss, reset button or freeze'
}

# The stop code and its first parameter in the header of a kernel dump (64-bit: "PAGEDU64", code at 0x38, parameter 1 at
# 0x40). Only the first 72 bytes are read. $null: not such a file, or it cannot be read.
function Read-DomainOSDumpCode([string]$Path) {
    try {
        $f = New-Object IO.FileStream($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
        try { $b = New-Object byte[] 72; $n = $f.Read($b, 0, 72) } finally { $f.Dispose() }
        if ($n -lt 72 -or [Text.Encoding]::ASCII.GetString($b, 0, 8) -ne 'PAGEDU64') { return $null }
        return [pscustomobject]@{ Code = [BitConverter]::ToUInt32($b, 0x38); P1 = [BitConverter]::ToUInt64($b, 0x40) }
    } catch { return $null }
}
# What a live dump means: Hang = something stopped answering, otherwise only a report.
function Get-DomainOSLiveDumpKind([string]$Component, $Code) {
    if ($null -eq $Code) { return [pscustomobject]@{ Hang = $true; Card = ($Component -eq 'WATCHDOG'); Text = $Component } }
    $hex = '0x{0:X}' -f $Code.Code
    $hang = $true; $card = $true
    $t = switch ([int64]$Code.Code) {
        0x141 { "graphics card, one part hung and was reset ($hex)" }
        0x142 { "graphics card, one part hung and was reset ($hex)" }
        0x117 { "graphics card, reset as a whole ($hex)" }
        0x1A8 {
            $hang = $false
            if (@(1, 2, 8) -contains $Code.P1) { "graphics report asked for with a key or button ($hex)" }
            elseif ($Code.P1 -eq 10) { "a monitor was connected but got no picture ($hex)" }
            else { "graphics report ($hex)" }
        }
        { @(0x193, 0x1B0, 0x1B8) -contains $_ } { $hang = $false; "graphics report without a reset ($hex)" }
        default { $card = $false; "$Component ($hex)" }
    }
    return [pscustomobject]@{ Hang = $hang; Card = $card; Text = [string]$t }
}

# What an event of a graphics driver says. Rank: the lower, the more it tells (shown for the whole incident). Level:
# WARN = counts from the first time; WEAK = a game, the driver or the clocks may be behind it, counts from two incidents a
# week; INFO = only said; '' = a companion of another event. NVIDIA: the last text of the event, the message itself is
# missing in Windows. The codes name what failed, not why.
function Get-DomainOSGpuEvent([string]$Provider, [int]$Id, [string]$Text) {
    $k = { param($rank, $level, $what, $do) [pscustomobject]@{ Rank = $rank; Level = $level; What = $what; Do = $do } }
    $clocks = 'Go back to stock graphics clocks and voltages first; then reinstall the driver from the maker''s site.'
    if ($Id -eq 4101) { return & $k 50 'WARN' 'Windows reset the graphics driver' $clocks }
    if ($Provider -ne 'nvlddmkm') { return & $k 60 'WARN' 'the graphics driver reported an error' $clocks }
    if ($Id -eq 111) { return & $k 1 'WARN' 'the card''s extra power is missing' 'Turn the PC off and check the power cable of the graphics card and its plugs, then the power supply.' }
    if ($Id -eq 14) {
        if ($Text -match 'fallen off the bus') { return & $k 2 'WARN' 'the driver lost contact with the card' 'Remove the overclock or undervolt, reseat the card without a riser cable and check its power cable.' }
        if ($Text -cmatch '^EDC \d|\bECC\b|Row Remapper|Page Retirement' -or $Text -match 'memory subsystem timeout') { return & $k 3 'WARN' 'a video memory problem' 'Remove the memory overclock of the card. If it comes back at stock clocks, have the card tested under its warranty.' }
        if ($Text -match '^([0-9a-f]{8}\s*){8}\.?$') { return & $k 4 'WARN' 'the card''s internal controller stopped' 'Remove the overclock or undervolt; then try another driver version.' }
        if ($Text -match 'CTX SWITCH TIMEOUT') { return & $k 5 'WARN' 'the card did not switch tasks in time' 'Go back to stock graphics clocks first; then try another driver version.' }
        if ($Text -match 'CMDre') { return & $k 22 'WEAK' 'a display output error' 'Check the monitor cable; then try another driver version.' }
        if ($Text -match 'recovery action changed') { return & $k 90 '' 'a follow-up message' '' }
    }
    if ($Id -in 109, 110, 114) { return & $k 6 'WARN' 'the driver reported heat or a sensor problem' 'Remove the overclock and check the fans and the cooling of the card.' }
    if ($Id -eq 153) {
        if ($Text -match 'Error occurred on GPUID|MemorySelfRefresh exit') { return & $k 91 '' 'a companion message' '' }
        if ($Text -match 'UCodeReset|GpuRcReset|BusReset|ForcedReset') { return & $k 40 'WARN' 'the driver reset the card' 'Go back to stock graphics clocks first; then try another driver version; then check the power cable and the slot.' }
        if ($Text -match '\bRe(set|setting|starting)\b') { return & $k 41 'WARN' 'Windows reset the whole card' 'Go back to stock graphics clocks first; then try another driver version; then check the power cable and the slot.' }
    }
    if ($Id -in 8, 11, 13, 32 -or ($Id -eq 14 -and $Text -cmatch 'Class Error|HCE_DBG0|intr0|FAULT_')) { return & $k 20 'WEAK' 'the card rejected or could not finish work' 'Only in one game: repair that game or try another driver version. In several games: go back to stock graphics clocks first.' }
    return & $k 55 'WEAK' 'an error without a readable cause' $clocks
}
# Rows closer than 30 s belong to one incident (our own limit): one reset of a card writes about three rows.
function Get-DomainOSGpuIncidents($Events) {
    $out = New-Object System.Collections.Generic.List[object]; $cur = $null; $prev = $null
    foreach ($e in @($Events | Sort-Object TimeCreated)) {
        $text = [string](Get-EventTexts $e | Select-Object -Last 1)
        $kind = Get-DomainOSGpuEvent $e.ProviderName $e.Id $text
        if (-not $cur -or ($e.TimeCreated - $prev).TotalSeconds -ge 30) { $cur = [pscustomobject]@{ Kind = $null; Level = ''; Time = $null; Text = ''; Source = '' }; $out.Add($cur) }
        $prev = $e.TimeCreated; $cur.Time = $e.TimeCreated
        if ($kind.Level -eq 'WARN' -or -not $cur.Level) { $cur.Level = $kind.Level }   # a reset counts, whatever names the incident
        if (-not $cur.Kind -or $kind.Rank -lt $cur.Kind.Rank) { $cur.Kind = $kind; $cur.Text = $text; $cur.Source = "$($e.ProviderName) $($e.Id)" }
    }
    return @($out | Where-Object { $_.Level })
}

function Test-WindowsHealth {
    $area = 'Windows health'
    if (-not $Quick) {
        if (-not $AfterInstall) { Write-Host '  DISM CheckHealth (up to 5 minutes) ...' }
        $r = Invoke-WithTimeout { (Repair-WindowsImage -Online -CheckHealth -ErrorAction Stop).ImageHealthState.ToString() } 300
        if (-not $r.Ok) { Add-Result 'WARN' $area 'Component store (DISM CheckHealth)' '' "could not run: $($r.Error)" }
        else {
            $h = [string](@($r.Data)[-1])
            if ($h -eq 'Healthy') { Add-Result 'PASS' $area 'Component store (DISM CheckHealth)' 'Healthy' $h }
            elseif ($h -eq 'Repairable') { Add-Result 'FAIL' $area 'Component store (DISM CheckHealth)' 'Healthy' $h '' 'Run as administrator: DISM /Online /Cleanup-Image /RestoreHealth, then restart and run Check in Domain OS Setup.' }
            else { Add-Result 'FAIL' $area 'Component store (DISM CheckHealth)' 'Healthy' $h '' 'Windows cannot repair itself: an in-place upgrade (Windows setup, "keep files and apps") fixes it.' }
        }
        if (-not $AfterInstall) { Write-Host '  sfc /verifyonly (can take several minutes) ...' }
        $since = Get-Date
        $r = Invoke-Tool (Join-Path $env:SystemRoot 'System32\sfc.exe') '/verifyonly' 1800 ([Text.Encoding]::Unicode)
        if ($r.TimedOut) { Add-Result 'WARN' $area 'System files (sfc /verifyonly)' '' 'no answer within 30 minutes' }
        else {
            $out = ($r.Output -replace "`0", '')
            # The result is in CBS.log in English whatever the display language: "[SR]" lines of this run.
            $sr = @()
            try {
                $fs = New-Object IO.FileStream((Join-Path $env:SystemRoot 'Logs\CBS\CBS.log'), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]'ReadWrite, Delete')
                try {
                    if ($fs.Length -gt 8MB) { [void]$fs.Seek(-8MB, [IO.SeekOrigin]::End) }
                    $from = $since.AddSeconds(-5).ToString('yyyy-MM-dd HH:mm:ss')
                    # CBS.log lines start with "yyyy-MM-dd HH:mm:ss": compared as text, which sorts like the time.
                    $sr = @(((New-Object IO.StreamReader($fs)).ReadToEnd() -split "\r?\n") | Where-Object {
                        $_ -match '^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}).*\[SR\]' -and [string]::CompareOrdinal($Matches[1], $from) -ge 0 })
                } finally { $fs.Dispose() }
            } catch { }
            $corrupt = @($sr | Where-Object { $_ -match 'corrupt|do not match|Cannot repair|could not' })
            if ($out -match 'did not find any integrity violations' -or ($sr.Count -gt 0 -and $corrupt.Count -eq 0 -and ($sr -match 'Verify complete'))) { Add-Result 'PASS' $area 'System files (sfc /verifyonly)' 'no integrity violations' 'none found' }
            elseif ($out -match 'found integrity violations' -or $corrupt.Count -gt 0) { Add-Result 'FAIL' $area 'System files (sfc /verifyonly)' 'no integrity violations' "violations found ($($corrupt.Count) lines in CBS.log)" '' 'Run as administrator: DISM /Online /Cleanup-Image /RestoreHealth, then restart and run Check in Domain OS Setup.' }
            elseif ($out -match 'could not perform|could not start') { Add-Result 'WARN' $area 'System files (sfc /verifyonly)' '' (($out -split "`n" | Where-Object { $_.Trim() } | Select-Object -Last 1) -join '') '' 'The Windows Modules Installer service (TrustedInstaller) must be able to start (Manual).' }
            else { Add-Result 'WARN' $area 'System files (sfc /verifyonly)' '' "result not recognised (exit code $($r.ExitCode)); see %WINDIR%\Logs\CBS\CBS.log" }
        }
    } else { Add-Result 'SKIP' $area 'DISM CheckHealth and sfc /verifyonly' '' 'left out (-Quick)' }

    # Devices with a driver problem
    try {
        $dev = @(Get-CimInstance -ClassName Win32_PnPEntity -Filter 'ConfigManagerErrorCode <> 0' -OperationTimeoutSec 60 -ErrorAction Stop)
        foreach ($d in $dev) {
            $code = [int]$d.ConfigManagerErrorCode
            $name = if ($d.Name) { $d.Name } else { $d.DeviceID }
            if ($code -eq 22) { Add-Result 'INFO' $area "Device switched off: $name" '' 'code 22 (disabled in Device Manager)' }
            elseif ($code -eq 45) { Add-Result 'INFO' $area "Device not connected: $name" '' 'code 45' }
            elseif ($code -eq 28) { Add-Result 'WARN' $area "Device without a driver: $name" 'a driver' 'code 28' '' 'Install the driver from the maker of the device or the motherboard (see the driver guide).' }
            else { Add-Result 'WARN' $area "Device with a problem: $name" 'code 0' "code $code" '' 'Device Manager shows the reason; reinstalling the maker''s driver usually fixes it.' }
        }
        if ($dev.Count -eq 0) { Add-Result 'PASS' $area 'Devices with a driver problem' 'none' 'none' }
    } catch { Add-Result 'WARN' $area 'Devices' '' "cannot be listed: $($_.Exception.Message)" }

    # Pending restart
    $pending = @()
    if (Test-RegKey $hklm 'SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') { $pending += 'Windows components' }
    if (Test-RegKey $hklm 'SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') { $pending += 'Windows Update' }
    if ((Read-RegValue $hklm 'SYSTEM\CurrentControlSet\Control\Session Manager' 'PendingFileRenameOperations').Exists) { $pending += 'files to replace at the next start' }
    if ($pending.Count -gt 0) { Add-Result 'WARN' $area 'Restart pending' 'none' ($pending -join ', ') '' 'Restart the computer (after an install of Domain OS this is expected).' }
    else { Add-Result 'PASS' $area 'Restart pending' 'none' 'none' }

    # Windows Update (no scan is started)
    try {
        $wu = Get-Service -Name 'wuauserv' -ErrorAction Stop
        $st = [string](Read-RegValue $hklm 'SYSTEM\CurrentControlSet\Services\wuauserv' 'Start').Data
        if ($st -eq '4') { Add-Result 'FAIL' $area 'Windows Update service' 'not disabled' 'disabled' '' 'Domain OS never switches it off: another tool did. Security updates do not arrive; set it back to Manual.' }
        else { Add-Result 'PASS' $area 'Windows Update service' 'not disabled' ("start type $st, $($wu.Status)") }
    } catch { Add-Result 'FAIL' $area 'Windows Update service' 'there' 'not there' '' 'Windows Update was removed by another tool: an in-place upgrade brings it back.' }
    try {
        $res = (New-Object -ComObject Microsoft.Update.AutoUpdate).Results
        foreach ($p in @(@('LastSearchSuccessDate', 'Last successful search for updates'), @('LastInstallationSuccessDate', 'Last successful update install'))) {
            $d = $res.($p[0])
            if (-not $d -or ([datetime]$d).Year -lt 2000) { Add-Result 'WARN' $area $p[1] 'within 14 days' 'never' '' 'Settings > Windows Update > Check for updates.' }
            elseif (([datetime]$d) -lt (Get-Date).AddDays(-14)) { Add-Result 'WARN' $area $p[1] 'within 14 days' ([datetime]$d).ToString('yyyy-MM-dd') '' 'Settings > Windows Update > Check for updates.' }
            else { Add-Result 'PASS' $area $p[1] 'within 14 days' ([datetime]$d).ToString('yyyy-MM-dd') }
        }
    } catch { Add-Result 'WARN' $area 'Windows Update history' '' "cannot be read: $($_.Exception.Message)" }

    # Disks
    $r = Invoke-WithTimeout {
        foreach ($d in @(Get-PhysicalDisk -ErrorAction Stop)) {
            $c = $null; try { $c = $d | Get-StorageReliabilityCounter -ErrorAction Stop } catch { }
            [pscustomobject]@{ Name = $d.FriendlyName; Health = [string]$d.HealthStatus; Status = (@($d.OperationalStatus) -join ','); Media = [string]$d.MediaType
                Wear = $(if ($c) { $c.Wear } else { $null }); Temp = $(if ($c) { $c.Temperature } else { $null }); ReadErr = $(if ($c) { $c.ReadErrorsUncorrected } else { $null }) }
        }
    } 90
    if (-not $r.Ok) { Add-Result 'WARN' $area 'Disks' '' "cannot be read: $($r.Error)" }
    else {
        foreach ($d in @($r.Data)) {
            $extra = @()
            if ($null -ne $d.Wear) { $extra += "wear $($d.Wear)%" }
            if ($null -ne $d.Temp -and [int]$d.Temp -gt 0) { $extra += "$($d.Temp) C" }
            if ($null -ne $d.ReadErr -and [long]$d.ReadErr -gt 0) { $extra += "$($d.ReadErr) uncorrected read errors" }
            $txt = "$($d.Health), $($d.Status)" + $(if ($extra.Count) { ', ' + ($extra -join ', ') } else { '' })
            if ($d.Health -ne 'Healthy') { Add-Result 'FAIL' $area "Disk $($d.Name)" 'Healthy' $txt '' 'Back up your files now and check the disk with its maker''s tool.' }
            elseif (($null -ne $d.Wear -and [int]$d.Wear -ge 90) -or ($null -ne $d.ReadErr -and [long]$d.ReadErr -gt 0)) { Add-Result 'WARN' $area "Disk $($d.Name)" 'Healthy, little wear' $txt '' 'Keep a backup; check the disk with its maker''s tool.' }
            else { Add-Result 'PASS' $area "Disk $($d.Name)" 'Healthy' $txt }
        }
    }

    # Free space on the system drive
    try {
        $ld = Get-CimInstance -ClassName Win32_LogicalDisk -Filter ("DeviceID='{0}'" -f $env:SystemDrive) -OperationTimeoutSec 30 -ErrorAction Stop
        $free = [math]::Round($ld.FreeSpace / 1GB, 1); $pct = [math]::Round(100 * $ld.FreeSpace / $ld.Size)
        $txt = "$free GB free ($pct %)"
        if ($free -lt 5) { Add-Result 'FAIL' $area "Free space on $($env:SystemDrive)" 'at least 20 GB' $txt '' 'Windows updates and games need room: empty the Recycle Bin, run Disk Cleanup, move or uninstall games.' }
        elseif ($free -lt 20 -or $pct -lt 10) { Add-Result 'WARN' $area "Free space on $($env:SystemDrive)" 'at least 20 GB' $txt '' 'Free some space: Settings > System > Storage.' }
        else { Add-Result 'PASS' $area "Free space on $($env:SystemDrive)" 'at least 20 GB' $txt }
    } catch { Add-Result 'WARN' $area 'Free space' '' "cannot be read: $($_.Exception.Message)" }

    # Unexpected shutdowns and blue screens (7 days). Event 1001 comes at the next start from wininit > WerFault, without the
    # WerSvc service and before the policy that switches error reporting off is read, so it works with Domain OS too.
    # Kernel-Power 41 carries the stop code as well (BugcheckCode; 0 = no stop code was left) and what the PC was doing.
    # One stop writes both 41 and 6008: 6008 counts only without a 41 next to it.
    try {
        $ev = @(Get-Events @{ LogName = 'System'; Id = 41, 142, 6008, 1001; StartTime = (Get-Date).AddDays(-7) } | Where-Object {
            ($_.Id -in 41, 142 -and $_.ProviderName -eq 'Microsoft-Windows-Kernel-Power') -or ($_.Id -eq 6008 -and $_.ProviderName -eq 'EventLog') -or ($_.Id -eq 1001 -and $_.ProviderName -match 'WER-SystemErrorReporting|BugCheck') })
        $bsod = @(); $lost = @()
        foreach ($e in @($ev | Where-Object { $_.Id -eq 1001 })) { $bsod += [pscustomobject]@{ Time = $e.TimeCreated; Code = $(if ([string]$e.Message -match '0x[0-9a-fA-F]{8}') { $Matches[0] } else { '' }) } }
        $dogs = @($ev | Where-Object { $_.Id -eq 142 }); $power = @($ev | Where-Object { $_.Id -eq 41 })
        $near = { param($list, $e, $min) @($list | Where-Object { [math]::Abs(($_.TimeCreated - $e.TimeCreated).TotalMinutes) -lt $min }).Count -gt 0 }
        foreach ($e in @($ev | Where-Object { $_.Id -eq 41 -or ($_.Id -eq 6008 -and -not (& $near $power $_ 10)) })) {
            $code = 0
            if ($e.Id -eq 41) { try { $code = [int64](Get-EventNumber $e 'BugcheckCode') } catch { } }
            if ($code -eq 0) { $lost += $e }
            elseif (@($bsod | Where-Object { [math]::Abs(($_.Time - $e.TimeCreated).TotalMinutes) -lt 10 }).Count -eq 0) { $bsod += [pscustomobject]@{ Time = $e.TimeCreated; Code = ('0x{0:x8}' -f $code) } }
        }
        # A blue screen also leaves "the previous shutdown was unexpected" (6008): one event, reported once.
        $lost = @($lost | Where-Object { $l = $_; @($bsod | Where-Object { [math]::Abs(($_.Time - $l.TimeCreated).TotalMinutes) -lt 10 }).Count -eq 0 })
        if ($bsod.Count -gt 0) { Add-Result 'FAIL' $area 'Blue screens (7 days)' 'none' ("$($bsod.Count): " + (($bsod | Select-Object -First 5 | ForEach-Object { $_.Time.ToString('yyyy-MM-dd HH:mm') + $(if ($_.Code) { " stop code $($_.Code) $(Get-DomainOSStopCodeName $_.Code)" } else { '' }) }) -join ', ')) '' 'A driver, an overclock, an undervolt or the memory profile (XMP/EXPO) is the usual cause.' }
        if ($lost.Count -gt 0) { Add-Result 'WARN' $area 'Unexpected shutdowns (7 days)' 'none' ("$($lost.Count): " + (($lost | Select-Object -First 5 | ForEach-Object {
            $_.TimeCreated.ToString('yyyy-MM-dd HH:mm') + ' ' + $(if ($_.Id -eq 41) { Get-DomainOSStopKind $_ (& $near $dogs $_ 10) } else { '(Windows left no details)' }) }) -join '; ')) '' 'The time is that of the next start. While running: power loss, the reset button, a freeze, or a crash that left no stop code (power supply, overclock, heat). Around sleep, hibernation or Fast Startup: update the BIOS and the chipset and storage drivers first. "While asleep" can also be a power cut.' }
        if ($bsod.Count -eq 0 -and $lost.Count -eq 0) { Add-Result 'PASS' $area 'Blue screens and unexpected shutdowns (7 days)' 'none' 'none' }
    } catch { Add-Result 'WARN' $area 'Shutdown history' '' "cannot be read: $($_.Exception.Message)" }

    # How Windows started last (Kernel-Boot 27: 0 = in full, 1 = Fast Startup, 2 = from hibernation), and 30 days of failed
    # starts of the last two kinds and of firmware faults around sleep. Fast Startup itself is the user's own choice: it is
    # named only when something failed, or when Domain OS was applied and Windows has not started in full since.
    try {
        $kb = 'Microsoft-Windows-Kernel-Boot'; $kp = 'Microsoft-Windows-Kernel-Power'
        $ev = @(Get-Events @{ LogName = 'System'; Id = 16, 27, 29, 41, 137, 142, 601; StartTime = (Get-Date).AddDays(-30) } | Where-Object {
            ($_.ProviderName -eq $kb -and $_.Id -in 16, 27, 29) -or ($_.ProviderName -eq $kp -and $_.Id -in 41, 137, 142, 601) })
        $starts = @($ev | Where-Object { $_.Id -eq 27 } | Sort-Object TimeCreated)
        if ($starts.Count) {
            $type = [int](Get-EventNumber $starts[-1] 'BootType')
            $txt = $starts[-1].TimeCreated.ToString('yyyy-MM-dd HH:mm') + ', ' + $(switch ($type) { 0 { 'full start' } 1 { 'Fast Startup' } 2 { 'from hibernation' } default { "type $type" } })
            $applied = $null; try { $applied = [datetime]::ParseExact(([string]$history.When).Trim(), 'yyyy-MM-dd HH:mm:ss', [Globalization.CultureInfo]::InvariantCulture) } catch { }
            # only when the log reaches back to before the install: otherwise a full start may just be missing from it
            $stale = $type -in 1, 2 -and $applied -and $starts[0].TimeCreated -le $applied -and $starts[-1].TimeCreated -gt $applied -and @($starts | Where-Object { $_.TimeCreated -gt $applied -and (Get-EventNumber $_ 'BootType') -eq 0 }).Count -eq 0
            if ($stale) { Add-Result 'WARN' $area 'Last start of Windows' 'a full start after Domain OS was applied' $txt '' 'Use Restart once. Shut down with Fast Startup on, and hibernation, keep the old kernel, drivers and their settings, so a part of Domain OS is not in effect yet.' }
            else { Add-Result 'INFO' $area 'Last start of Windows' '' $txt }
        }
        $bad = @(foreach ($g in @($ev | Where-Object { $_.Id -ne 27 -and ($_.Id -ne 41 -or (Get-EventNumber $_ 'SleepInProgress') -eq 6) } | Group-Object Id)) {
            $what = switch ([int]$g.Name) { 16 { 'resume from hibernation failed' } 29 { 'Fast Startup failed' } 41 { 'stopped during Fast Startup' } 137 { 'the BIOS changed memory settings during sleep' } 142 { 'the hardware watchdog reset the PC' } 601 { 'hibernation switched off, its start file is too old or revoked' } }
            "$($g.Count) x $what (ID $($g.Name)), last $(($g.Group | Sort-Object TimeCreated | Select-Object -Last 1).TimeCreated.ToString('yyyy-MM-dd HH:mm'))" })
        if ($bad.Count) {
            $adv = 'Update the BIOS, then the chipset and storage drivers; for ID 601 install the Windows updates.'
            if (@($ev | Where-Object { $_.Id -eq 29 -or ($_.Id -eq 41 -and (Get-EventNumber $_ 'SleepInProgress') -eq 6) }).Count) { $adv += ' If Fast Startup keeps failing, switch it off: Control Panel > Power Options > Choose what the power buttons do.' }
            $only137 = @($ev | Where-Object { $_.Id -ne 27 -and $_.Id -ne 41 -and $_.Id -ne 137 }).Count -eq 0 -and @($ev | Where-Object { $_.Id -eq 41 -and (Get-EventNumber $_ 'SleepInProgress') -eq 6 }).Count -eq 0
            if ($only137) { Add-Result 'INFO' $area 'Sleep, Fast Startup and firmware faults (30 days)' 'none' ($bad -join '; ') '' 'Harmless while sleep works. Otherwise update the BIOS.' }
            else { Add-Result 'WARN' $area 'Sleep, Fast Startup and firmware faults (30 days)' 'none' ($bad -join '; ') '' $adv }
        }
        else { Add-Result 'PASS' $area 'Sleep, Fast Startup and firmware faults (30 days)' 'none' 'none' }
    } catch { Add-Result 'WARN' $area 'Start history' '' "cannot be read: $($_.Exception.Message)" }

    # Critical and error events of 24 h, grouped by source and ID (top 20)
    try {
        $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'System', 'Application'; Level = 1, 2; StartTime = (Get-Date).AddHours(-24) } -MaxEvents 5000 -ErrorAction SilentlyContinue)
        $groups = @($ev | Group-Object -Property { "$($_.LogName) | $($_.ProviderName) | $($_.Id)" } | Sort-Object Count -Descending | Select-Object -First 20)
        foreach ($g in $groups) {
            $msg = (([string]$g.Group[0].Message) -split "`n")[0].Trim()
            if ($msg.Length -gt 140) { $msg = $msg.Substring(0, 140) + '...' }
            Add-Result 'INFO' 'Errors in the event logs (24 h)' "$($g.Count) x $($g.Name)" '' $msg
        }
        if ($ev.Count -eq 0) { Add-Result 'PASS' 'Errors in the event logs (24 h)' 'Critical and error events' '' 'none' }
        else { Add-Result 'INFO' 'Errors in the event logs (24 h)' "$($ev.Count) critical/error events in total" '' 'Many are harmless (services that time out at start, apps that close badly); look closer at ones that repeat or match a problem you see.' }
    } catch { Add-Result 'WARN' $area 'Event logs' '' "cannot be read: $($_.Exception.Message)" }
}

# 'integrated', 'discrete' or '' (cannot tell) for a display adapter, from its PCI vendor (PNPDeviceID) and its name.
# NVIDIA is always a card. Intel: the Arc cards have a model number (A380, A770, B580, Pro A40); UHD, Iris Xe, HD Graphics
# and "Arc Graphics" / "Arc 140V" of Core Ultra are built into the processor. AMD: RX, Pro, VII and FirePro are cards;
# "Radeon(TM) Graphics", "Radeon 780M", "Vega 8" are built in. Anything else is not guessed.
function Get-DomainOSGpuKind([string]$Name, [string]$PnpId) {
    if ($PnpId -match 'VEN_10DE') { return 'discrete' }
    if ($PnpId -match 'VEN_8086') {
        if ($Name -match 'Arc.*\b(Pro\s+)?[AB]\d{2,3}[A-Z]?\b' -or $Name -match 'Iris.*Xe MAX') { return 'discrete' }
        return 'integrated'
    }
    if ($PnpId -match 'VEN_1002') {
        if ($Name -match '\bRX\b|Radeon Pro|Radeon VII|FirePro') { return 'discrete' }
        if ($Name -match 'Radeon(\(TM\))?( \d{3}M)? Graphics|Vega \d+|Radeon(\(TM\))? \d{3}M') { return 'integrated' }
    }
    return ''
}

# Windows' own view of the power source and Energy saver (battery saver): WinRT Windows.System.Power.PowerManager
# (PowerSupplyStatus NotPresent = on battery; EnergySaverStatus On), else WinForms PowerStatus.PowerLineStatus for the
# power source. $null = not known.
function Get-DomainOSPowerState {
    $s = @{ OnBattery = $null; Saver = $null }
    try {
        $pm = 'Windows.System.Power.PowerManager,Windows.System.Power,ContentType=WindowsRuntime' -as [type]
        if ($pm) {
            $s.OnBattery = ([string]$pm::PowerSupplyStatus -eq 'NotPresent')
            $s.Saver = ([string]$pm::EnergySaverStatus -eq 'On')
        }
    } catch { }
    if ($null -eq $s.OnBattery) {
        try {
            Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
            $l = [string][System.Windows.Forms.SystemInformation]::PowerStatus.PowerLineStatus
            if ($l -eq 'Offline') { $s.OnBattery = $true } elseif ($l -eq 'Online') { $s.OnBattery = $false }
        } catch { }
    }
    return $s
}

# The memory channel a module sits in, from the slot names the board reports (BankLabel + DeviceLocator): "P0 CHANNEL A",
# "ChannelA-DIMM0", "Controller1-ChannelB-DIMM1", "DIMM_A2", "DIMMB1". '' when the names do not say it ("BANK 0",
# "DIMM 1"): then nothing is guessed.
function Get-DomainOSMemoryChannel($Module) {
    $t = "$($Module.BankLabel) $($Module.DeviceLocator)"
    $ctl = ''; if ($t -match 'Controller\s*(\d+)') { $ctl = "controller $($Matches[1]) " }
    if ($t -match 'Channel\s*([A-H])(?![A-Za-z])') { return $ctl + $Matches[1].ToUpper() }
    if ($t -match 'DIMM[\s_-]*([A-H])\s*\d') { return $ctl + $Matches[1].ToUpper() }
    return ''
}

# ---- Traces of instability (interactive only; since 2.5.17) --------------------------------------------------------------
# What Windows records without a blue screen: live kernel dumps, drive errors and resets; and debugging modes somebody left
# on. Read-only, each part on its own, never FAIL. Shown under "Hardware and stability".
function Test-StabilityTraces {
    $area = 'Hardware and stability'
    $since = (Get-Date).AddDays(-7)

    # 1. Live kernel dumps. The stop code in the header of the file tells a hang (0x141: a part of the graphics card, 0x117:
    # the whole card) from a report somebody asked for with a key or a monitor without a picture (0x1A8). Such resets do not
    # count towards the limit that ends in a blue screen (5 in 60 s). A big dump and its small copy have one name: one
    # event. A folder without files proves little: Windows may remove the small dumps at a restart.
    try {
        $root = Join-Path $env:SystemRoot 'LiveKernelReports'
        $all = @(); if (Test-Path -LiteralPath $root) { $all = @(Get-ChildItem -LiteralPath $root -Recurse -File -Filter '*.dmp' -ErrorAction Stop) }
        $dumps = @(foreach ($g in @($all | Group-Object BaseName)) {
            $code = $null; foreach ($f in $g.Group) { if (-not $code) { $code = Read-DomainOSDumpCode $f.FullName } }
            $kind = Get-DomainOSLiveDumpKind (($g.Name -split '-')[0]) $code
            [pscustomobject]@{ Time = ($g.Group | Sort-Object LastWriteTime | Select-Object -First 1).LastWriteTime; Hang = $kind.Hang; Card = $kind.Card; Text = $kind.Text }
        })
        $list = { param($d) (@($d | Group-Object Text | Sort-Object Count -Descending | ForEach-Object { "$($_.Count) x $($_.Name), last $(($_.Group | Sort-Object Time | Select-Object -Last 1).Time.ToString('yyyy-MM-dd HH:mm'))" }) -join '; ') }
        $new = @($dumps | Where-Object { $_.Time -ge $since }); $old = @($dumps | Where-Object { $_.Time -lt $since })
        $hang = @($new | Where-Object { $_.Hang }); $said = @($new | Where-Object { -not $_.Hang })
        if ($hang.Count) {
            $adv = @()
            if (@($hang | Where-Object { $_.Card }).Count) { $adv += 'Graphics card: an unstable overclock or undervolt, heat, a damaged driver install or a game can be behind it. Go back to stock clocks and check again in a few days; if new ones come, try another driver version.' }
            if (@($hang | Where-Object { -not $_.Card }).Count) { $adv += 'The name is the part of Windows whose driver hung (NDIS: network, USB: a device or its port): update that driver.' }
            Add-Result 'WARN' $area 'Hangs without a blue screen (live dumps, 7 days)' 'none' (& $list $hang) '' ('A driver hung and Windows went on without a blue screen. ' + ($adv -join ' '))
        }
        else { Add-Result 'PASS' $area 'Hangs without a blue screen (live dumps, 7 days)' 'none' 'none kept (Windows may remove them at a restart)' }
        if ($said.Count) { Add-Result 'INFO' $area 'Graphics reports that are not hangs (7 days)' '' (& $list $said) }
        if ($old.Count) { Add-Result 'INFO' $area 'Older live dumps' '' (& $list $old) }
    } catch { Add-Result 'WARN' $area 'Live dumps' '' "cannot be read: $($_.Exception.Message)" }

    # 2. Drives: disk 7 / 11 / 51 / 153 (bad block, controller error, paging error, retried request), 129 of the storage
    # driver (the device was reset; other sources use 129 too, for example the time service), Ntfs 55 / 98 / 140 (98 is also
    # written as "the volume is healthy", so only warnings and errors count).
    try {
        $ev = @(Get-Events @{ LogName = 'System'; StartTime = $since; Level = 1, 2, 3; Id = 7, 11, 51, 153, 129, 55, 98, 140 } | Where-Object {
            ($_.ProviderName -eq 'disk' -and @(7, 11, 51, 153) -contains $_.Id) -or
            ($_.Id -eq 129 -and $_.ProviderName -notlike 'Microsoft-Windows-*' -and $_.ProviderName -match 'stor|nvme|ahci|raid|scsi|vmd') -or
            ($_.ProviderName -match '^(Microsoft-Windows-)?Ntfs$' -and @(55, 98, 140) -contains $_.Id) })
        if ($ev.Count -eq 0) { Add-Result 'PASS' $area 'Drive errors and resets (7 days)' 'none' 'none' }
        else {
            $last = ($ev | Sort-Object TimeCreated -Descending | Select-Object -First 1).TimeCreated.ToString('yyyy-MM-dd HH:mm')
            $src = (($ev | Group-Object { "$($_.ProviderName) $($_.Id)" } | Sort-Object Count -Descending | ForEach-Object { "$($_.Count) x $($_.Name)" }) -join ', ')
            Add-Result 'WARN' $area 'Drive errors and resets (7 days)' 'none' "$src, last $last" '' 'A drive answered with an error or had to be reset: this shows as freezes of a second or longer. Copy important files first. Then check the cable or reseat the NVMe drive, update its firmware and look at its health in the maker''s tool. A USB stick or an external drive pulled out while in use writes such events too: Event Viewer > System names the drive.'
        }
    } catch { Add-Result 'WARN' $area 'Drive errors' '' "cannot be read: $($_.Exception.Message)" }

    # 3. Debugging modes left on. The options of this start are read from the registry: the words there are the same in every
    # language, bcdedit translates its "Yes".
    try {
        $on = @(); $fix = @()
        $r = Read-RegValue $hklm 'SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' 'VerifyDrivers'
        if ($r.Exists -and ([string]$r.Data).Trim()) { $on += "Driver Verifier ($(([string]$r.Data).Trim()))"; $fix += 'verifier /reset' }
        $r = Read-RegValue $hklm 'SYSTEM\CurrentControlSet\Control' 'SystemStartOptions'
        $o = ' ' + [string]$r.Data + ' '
        if ($o -match '\s/?SAFEBOOT:') { $on += 'safe mode'; $fix += 'bcdedit /deletevalue {current} safeboot (only if Windows starts in safe mode every time)' }
        if ($o -match '\s/?TESTSIGNING\s') { $on += 'test signing'; $fix += 'bcdedit /set testsigning off' }
        if ($o -match '\s/?DISABLE_INTEGRITY_CHECKS\s') { $on += 'driver signature checks off'; $fix += 'bcdedit /set nointegritychecks off' }
        if ($o -match '\s/?DEBUG(=\S*)?\s') { $on += 'kernel debugging'; $fix += 'bcdedit /debug off' }
        if ($on.Count) { Add-Result 'WARN' $area 'Debugging modes left on' 'none' ($on -join ', ') '' ('These modes are for driver developers: they slow Windows down or let unsigned drivers in, and anti-cheats refuse some of them. If you do not need them, as administrator: ' + ($fix -join '; ') + '. Then restart.') }
        elseif ($r.Exists) { Add-Result 'PASS' $area 'Debugging modes left on' 'none' 'none' }
        else { Add-Result 'SKIP' $area 'Debugging modes left on' '' 'Windows does not show the options of this start' }
    } catch { Add-Result 'WARN' $area 'Debugging modes' '' "cannot be read: $($_.Exception.Message)" }
}

# USB and Bluetooth devices that dropped out in 14 days. Counts and names only: a cable pulled out by hand writes the same
# "gone from the bus" (1010), so only a device that is back within 10 s, three times or more, counts. The logs of
# Kernel-PnP and of the USB controller may be off: that is said, not taken for "none".
function Test-UsbDropouts {
    $area = 'Hardware and stability'
    $since = (Get-Date).AddDays(-14); $most = 3000
    $unread = @(); $warn = @(); $info = @()
    $read = { param($log, $ids, $provider)
        try { return @(Get-Events @{ LogName = $log; Id = $ids; StartTime = $since } $most | Where-Object { $_.ProviderName -match $provider }) }
        catch { Set-Variable -Name unread -Value (@($unread) + ($log -replace '^Microsoft-Windows-', '')) -Scope 1; return @() } }
    $id = { param($e) [string](Get-EventTexts $e | Where-Object { $_ -match '^(USB|HID|BTH\w*)\\' } | Select-Object -First 1) }
    $title = { param($i)
        foreach ($v in 'FriendlyName', 'DeviceDesc') { $r = Read-RegValue $hklm "SYSTEM\CurrentControlSet\Enum\$i" $v; if ($r.Exists -and [string]$r.Data) { return (([string]$r.Data) -split ';')[-1] + ' (' + (($i -split '\\')[0..1] -join '\') + ')' } }
        return (($i -split '\\')[0..1] -join '\') }
    $put = { param($count, $limit, $text) if ($count -ge $limit) { Set-Variable -Name warn -Value (@($warn) + $text) -Scope 1 } else { Set-Variable -Name info -Value (@($info) + $text) -Scope 1 } }

    # gone and back (1010 then 410), removed because the driver gave up (1011), could not start (411)
    $gone = @(& $read 'Microsoft-Windows-Kernel-PnP/Device Management' @(1010, 1011) 'Kernel-PnP')
    $conf = @(& $read 'Microsoft-Windows-Kernel-PnP/Configuration' @(410, 411) 'Kernel-PnP')
    $back = @{}; foreach ($e in @($conf | Where-Object { $_.Id -eq 410 })) { $i = & $id $e; if ($i) { if (-not $back.ContainsKey($i)) { $back[$i] = New-Object System.Collections.Generic.List[datetime] }; $back[$i].Add($e.TimeCreated) } }
    foreach ($g in @($gone | Where-Object { $_.Id -eq 1010 } | Group-Object { & $id $_ } | Where-Object { $_.Name })) {
        $n = @($g.Group | Where-Object { $t = $_.TimeCreated; $back.ContainsKey($g.Name) -and @($back[$g.Name] | Where-Object { ($_ - $t).TotalSeconds -ge 0 -and ($_ - $t).TotalSeconds -le 10 }).Count }).Count
        if ($n -ge 3) { & $put $n 3 "$n x gone and back within 10 s: $(& $title $g.Name)" }
    }
    foreach ($g in @($gone | Where-Object { $_.Id -eq 1011 } | Group-Object { & $id $_ } | Where-Object { $_.Name })) { & $put $g.Count 3 "$($g.Count) x removed after an error of its driver: $(& $title $g.Name)" }
    # problem codes that only mean "off", "not there now" or "after the restart": 14, 21, 22, 24, 45
    foreach ($g in @($conf | Where-Object { $_.Id -eq 411 -and @(14, 21, 22, 24, 45) -notcontains [int](Get-EventNumber $_ 'Problem') } | Group-Object { & $id $_ } | Where-Object { $_.Name })) { & $put $g.Count 3 "$($g.Count) x could not start: $(& $title $g.Name)" }

    $e = @(& $read 'Microsoft-Windows-USB-USBXHCI-Operational' @(50, 69) 'USBXHCI')
    if ($e.Count) { & $put $e.Count 3 "$($e.Count) x error of a USB controller (USBXHCI $((@($e | ForEach-Object { $_.Id } | Sort-Object -Unique)) -join ', '))" }
    $sys = @(& $read 'System' @(2, 3, 5, 7, 17) '^(HidBth|BTHUSB)$')
    $hid = @($sys | Where-Object { $_.ProviderName -eq 'HidBth' -and $_.Id -eq 2 })
    if ($hid.Count) {
        $day = [int](@($hid | Group-Object { $_.TimeCreated.ToString('yyyy-MM-dd') } | ForEach-Object { $_.Count } | Measure-Object -Maximum).Maximum)
        # one or two a day is a gamepad that switched itself off
        if ($day -ge 3) { & $put 3 3 "$($hid.Count) x a Bluetooth keyboard, mouse or gamepad dropped out, up to $day a day" }
    }
    $bt = @($sys | Where-Object { $_.ProviderName -eq 'BTHUSB' -and $_.Id -ne 2 })
    if ($bt.Count) { & $put $bt.Count 3 "$($bt.Count) x error of the Bluetooth adapter (BTHUSB $((@($bt | ForEach-Object { $_.Id } | Sort-Object -Unique)) -join ', '))" }

    $not = if ($unread.Count) { ' (not read: ' + ($unread -join ', ') + ')' } else { '' }
    $adv = 'Plug the device into another port on the back of the PC, without a hub, and try another cable; then update the chipset and Bluetooth drivers and the BIOS. A Bluetooth adapter works better on a short extension cable, away from USB 3 devices. These events do not prove what is broken: change one thing at a time and check again.'
    if ($warn.Count) { Add-Result 'WARN' $area 'USB and Bluetooth dropouts (14 days)' 'none' ((@($warn) + @($info) -join '; ') + $not) '' $adv }
    elseif ($info.Count) { Add-Result 'INFO' $area 'USB and Bluetooth dropouts (14 days)' '' (($info -join '; ') + $not) '' 'Once or twice is normal. If it goes on: another port, another cable, then the drivers.' }
    elseif ($unread.Count -ge 4) { Add-Result 'WARN' $area 'USB and Bluetooth dropouts (14 days)' 'none' "cannot be read: $($unread -join ', ')" }
    else { Add-Result 'PASS' $area 'USB and Bluetooth dropouts (14 days)' 'none' "none$not" }
}

# ---- Hardware and stability (interactive only; written for 2.3.6-2.3.9, part of the check since 2.5.11) -----------------
# Things Domain OS does not set but that decide how a game runs: hardware errors, graphics driver errors and resets, the
# graphics card's PCIe link, Resizable BAR, memory speed and channels, hardware GPU scheduling, Wi-Fi, the monitor on the
# built-in graphics, a laptop's power mode, processor and graphics slowdowns from heat or firmware limits. Read-only,
# each part on its own; a part that cannot be read says so. How the PC is built (8 lanes, Wi-Fi, a laptop's hybrid
# graphics) is INFO: it is a fact, not a fault. Nothing here is ever FAIL except fatal WHEA errors.
function Test-Hardware {
    $area = 'Hardware and stability'
    $since = (Get-Date).AddDays(-7)
    # A laptop (portable chassis type) or a PC with a battery: hybrid graphics and soldered or single-slot memory are
    # normal there. (A UPS can show as a battery too: that only turns two WARNs below into INFO.)
    $battery = @(); try { $battery = @(Get-CimInstance -ClassName Win32_Battery -OperationTimeoutSec 15 -ErrorAction Stop) } catch { }
    $portable = $false
    try {
        foreach ($e in @(Get-CimInstance -ClassName Win32_SystemEnclosure -OperationTimeoutSec 15 -ErrorAction Stop)) {
            foreach ($t in @($e.ChassisTypes)) { if (@(8, 9, 10, 11, 12, 14, 18, 21, 30, 31, 32) -contains [int]$t) { $portable = $true } }
        }
    } catch { }
    $laptop = $portable -or $battery.Count -gt 0

    # 1. WHEA: hardware errors the processor, memory or PCIe corrected (or could not) in 7 days. Warnings and errors only:
    # the source also writes information events.
    try {
        $ev = @(Get-Events @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WHEA-Logger'; Level = 1, 2, 3; StartTime = $since })
        # These events are written by a module of the Diagnostic Policy Service (whealogr.dll), not by the kernel: with the
        # service off the log stays empty whatever the hardware does. Domain OS leaves the service alone.
        $dps = try { [string](Get-Service -Name 'DPS' -ErrorAction Stop).Status } catch { 'not found' }
        if ($dps -ne 'Running') { Add-Result 'WARN' $area 'Diagnostic Policy Service (DPS)' 'Running' $dps '' 'This service writes the hardware errors (WHEA) into the log: while it is off, new errors are not recorded and an empty log says nothing. Another tweak tool usually switched it off. Put back (as administrator): sc config DPS start= auto, then restart.' }
        elseif ($ev.Count -eq 0) { Add-Result 'PASS' $area 'Hardware errors (WHEA, 7 days)' 'none' 'none' }
        foreach ($g in @($ev | Group-Object Id | Sort-Object Count -Descending)) {
            $id = [int]$g.Name
            $kind = Get-DomainOSWheaKind $id
            $last = ($g.Group | Sort-Object TimeCreated -Descending | Select-Object -First 1).TimeCreated.ToString('yyyy-MM-dd HH:mm')
            $txt = "$($g.Count) x ID $id, last $last"
            if ($id -eq 18 -or $id -eq 19) {
                $cpus = @($g.Group | ForEach-Object { try { Get-EventField $_ 'ApicId' } catch { } } | Where-Object { $null -ne $_ } | Group-Object | Sort-Object Count -Descending | Select-Object -First 4 | ForEach-Object { "$($_.Name) ($($_.Count) x)" })
                if ($cpus.Count) { $txt += ', processor (APIC ID) ' + ($cpus -join ', ') }
            }
            $adv = switch ($id) {
                { $_ -in 18, 19 } { 'The processor reports errors of its own: an unstable overclock, undervolt (PBO / Curve Optimizer) or too tight memory timings is the usual cause. Go back to stock settings and check again; the errors must stop.' }
                17 { 'Errors on a PCI Express link (graphics card or NVMe drive): reseat the card, avoid a riser cable, or set that slot one generation lower in the BIOS and check again.' }
                47 { 'Memory errors that were corrected: the XMP/EXPO profile or manual timings are not stable. Run a memory test (for example TestMem5 or OCCT) or go back to the plain profile.' }
                default { 'Event Viewer > System > source WHEA-Logger shows which device. Usual causes: overclock, memory profile, power supply, temperature.' }
            }
            if ($id -eq 1 -or $id -eq 18 -or $id -eq 20) { Add-Result 'FAIL' $area "Fatal hardware errors: $kind" 'none' $txt '' $adv }
            else { Add-Result 'WARN' $area "Hardware errors: $kind" 'none' $txt '' $adv }
        }
    } catch { Add-Result 'WARN' $area 'Hardware errors (WHEA)' '' "cannot be read: $($_.Exception.Message)" }

    # 2. Graphics driver errors and resets in 7 days: "Display" 4101 (the reset Windows does itself), what the NVIDIA driver
    # reports (Get-DomainOSGpuEvent), the AMD and Intel drivers' 13 / 14 / 153. Counted as incidents, not as rows. Asked in two
    # parts: Windows refuses a filter with more than about 20 numbers.
    try {
        $ev = @(foreach ($ids in @(4101, 8, 11, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23), @(24, 32, 34, 103, 105, 106, 109, 110, 111, 114, 153, 160, 161)) { Get-Events @{ LogName = 'System'; StartTime = $since; Id = $ids } })
        $ev = @($ev | Where-Object { ($_.Id -eq 4101 -and $_.ProviderName -eq 'Display') -or ($_.Id -ne 4101 -and $_.ProviderName -eq 'nvlddmkm') -or ($_.Id -in 13, 14, 153 -and $_.ProviderName -match '^(amdkmdag|amdwddmg|igfx)') })
        $cases = @(Get-DomainOSGpuIncidents $ev)
        if ($cases.Count -eq 0) { Add-Result 'PASS' $area 'Graphics driver errors and resets (7 days)' 'none' 'none' }
        else {
            $groups = @($cases | Group-Object { $_.Kind.What } | Sort-Object { $_.Group[0].Kind.Rank })
            $bad = @($groups | Where-Object { @($_.Group | Where-Object { $_.Level -eq 'WARN' }).Count -or $_.Count -ge 2 })
            $newest = $cases | Sort-Object Time | Select-Object -Last 1
            $txt = (@($groups | ForEach-Object { "$($_.Count) x $($_.Name) ($((@($_.Group | ForEach-Object { $_.Source } | Sort-Object -Unique)) -join ', '))" }) -join '; ') + ", last $($newest.Time.ToString('yyyy-MM-dd HH:mm'))"
            $raw = ([string](@($(if ($bad.Count) { $bad[0] } else { $groups[0] }).Group | Sort-Object Time | Select-Object -Last 1)[0].Text) -replace '\s+', ' ').Trim()
            if ($raw) { $txt += '. Text: ' + $raw.Substring(0, [math]::Min(100, $raw.Length)) }
            $adv = (@($(if ($bad.Count) { $bad } else { $groups }) | Select-Object -First 2 | ForEach-Object { $_.Group[0].Kind.Do } | Select-Object -Unique) -join ' ') + ' These events name what failed, not why.'
            if ($bad.Count) { Add-Result 'WARN' $area 'Graphics driver errors and resets (7 days)' 'none' $txt '' $adv }
            else { Add-Result 'INFO' $area 'Graphics driver errors and resets (7 days)' 'none' $txt '' ('Once a week is not a fault yet. If it comes back: ' + $adv) }
        }
    } catch { Add-Result 'WARN' $area 'Graphics driver resets' '' "cannot be read: $($_.Exception.Message)" }

    # 3. The graphics card's PCI Express link: lanes and generation now against what the card and the board allow.
    # NVIDIA: nvidia-smi knows the card's own maximum (an RTX 5060 has 8 lanes, its PCI config space may still say 16).
    # Others: the PCI device properties (DEVPKEY_PciDevice_* 9 current speed, 10 current width, 11 max speed, 12 max
    # width); there x8 of x16 is only INFO, because many cards are built with 8 lanes.
    $smi = Join-Path $env:SystemRoot 'System32\nvidia-smi.exe'
    $nvDone = $false
    if (Test-Path -LiteralPath $smi) {
        $r = Invoke-Tool $smi '--query-gpu=name,pcie.link.width.current,pcie.link.width.max,pcie.link.gen.gpumax,pcie.link.gen.hostmax,pcie.link.gen.max --format=csv,noheader,nounits' 30
        if (-not $r.TimedOut -and $r.ExitCode -eq 0) {
            foreach ($line in @($r.Output -split "`n" | Where-Object { $_ -match ',' })) {
                $f = @($line -split ',' | ForEach-Object { $_.Trim() })
                if ($f.Count -lt 6) { continue }
                $n = { param($x) if ($x -match '^\d+$') { [int]$x } else { 0 } }
                $cw = & $n $f[1]; $mw = & $n $f[2]; $gg = & $n $f[3]; $hg = & $n $f[4]; $mg = & $n $f[5]
                if (-not $cw -or -not $mw) { continue }
                $nvDone = $true
                # Cards built with 8 lanes (RTX 5060/4060, RX 7600 ...) still report a maximum of 16 (checked on an RTX 5060,
                # 2.3.7): x8 of x16 cannot be told from a bad slot, so it is INFO; fewer than 8 lanes is always a WARN.
                if ($cw -ge $mw) { Add-Result 'PASS' $area "PCIe lanes: $($f[0])" "x$mw" "x$cw" }
                elseif ($cw -eq 8 -and $mw -eq 16) { Add-Result 'INFO' $area "PCIe lanes: $($f[0])" '' 'x8 of x16: normal for a card built with 8 lanes (RTX 5060 / 4060, RX 7600 and most entry and mid cards); a card with 16 lanes on x8 sits in the wrong slot or on a riser' }
                else { Add-Result 'WARN' $area "PCIe lanes: $($f[0])" "x$mw" "x$cw" '' 'The card runs on fewer lanes than it can: a slot with fewer lanes, a riser, or dirty contacts. Put it in the top long slot (closest to the processor), without a riser, and reseat it. Some boards halve the slot when a second NVMe drive is used: see the board manual.' }
                if ($gg -and $hg -and $hg -lt $gg) { Add-Result 'INFO' $area "PCIe generation: $($f[0])" '' "the card supports Gen$gg, this slot/board Gen${hg}: the link runs at Gen${hg} (normal for this board; on an x8 card it costs a few percent at most)" }
                elseif ($mg) { Add-Result 'PASS' $area "PCIe generation: $($f[0])" "Gen$mg" "Gen$mg possible (the link slows down at rest to save power, that is normal)" }
            }
        }
    }
    if (-not $nvDone) {
        try {
            $gpus = @(Get-PnpDevice -Class Display -PresentOnly -ErrorAction Stop | Where-Object { $_.InstanceId -like 'PCI\*' -and $_.Status -eq 'OK' })
            $key = '{3AB22E31-8264-4B4E-9AF5-A8D2D8E33E62}'
            foreach ($g in $gpus) {
                $p = @{}
                foreach ($k in @(@(9, 'CurSpeed'), @(10, 'CurWidth'), @(11, 'MaxSpeed'), @(12, 'MaxWidth'))) {
                    try { $p[$k[1]] = (Get-PnpDeviceProperty -InstanceId $g.InstanceId -KeyName ("$key " + $k[0]) -ErrorAction Stop).Data } catch { $p[$k[1]] = $null }
                }
                $name = $g.FriendlyName
                if (-not $p.MaxWidth -or [int]$p.MaxWidth -eq 0 -or -not $p.CurWidth) { Add-Result 'SKIP' $area "PCIe link: $name" '' 'the card reports no PCI Express link (built into the processor)'; continue }
                $txt = "x$($p.CurWidth) of x$($p.MaxWidth)"
                if ($p.CurSpeed -and $p.MaxSpeed) { $txt += ', ' + (ConvertTo-DomainOSPcieGen ([int]$p.CurSpeed)) + ' of ' + (ConvertTo-DomainOSPcieGen ([int]$p.MaxSpeed)) }
                if ([int]$p.CurWidth -ge [int]$p.MaxWidth) { Add-Result 'PASS' $area "PCIe link: $name" "x$($p.MaxWidth)" ($txt + ' (a lower speed at rest is normal)') }
                elseif ([int]$p.CurWidth -eq 8 -and [int]$p.MaxWidth -eq 16) { Add-Result 'INFO' $area "PCIe link: $name" '' ($txt + ': normal for a card built with 8 lanes (most entry and mid cards); if yours has 16, check the slot (top long slot, no riser)') }
                else { Add-Result 'WARN' $area "PCIe link: $name" "x$($p.MaxWidth)" $txt '' 'The card runs on fewer lanes than it supports: a slot with fewer lanes, a riser, or dirty contacts. Put it in the top long slot (closest to the processor), without a riser, and reseat it.' }
            }
            if ($gpus.Count -eq 0) { Add-Result 'SKIP' $area 'PCIe link of the graphics card' '' 'no graphics card with a working driver found' }
        } catch { Add-Result 'WARN' $area 'PCIe link of the graphics card' '' "cannot be read: $($_.Exception.Message)" }
    }

    # 4. Resizable BAR: NVIDIA shows it as the BAR1 size (the whole video memory when it is on, 256 MB when off)
    if (Test-Path -LiteralPath $smi) {
        $r = Invoke-Tool $smi '-q -d MEMORY' 30
        if ($r.TimedOut -or $r.ExitCode -ne 0) { Add-Result 'SKIP' $area 'Resizable BAR (NVIDIA)' '' 'nvidia-smi gave no answer' }
        else {
            $fb = 0; $bar = 0; $blk = ''
            foreach ($line in ($r.Output -split "`n")) {
                if ($line -match '^\s*FB Memory Usage') { $blk = 'fb' } elseif ($line -match '^\s*BAR1 Memory Usage') { $blk = 'bar' } elseif ($line -match '^\s*\S.*Memory Usage') { $blk = '' }
                if ($line -match '^\s*Total\s*:\s*(\d+)\s*MiB') { if ($blk -eq 'fb' -and -not $fb) { $fb = [int]$Matches[1] } elseif ($blk -eq 'bar' -and -not $bar) { $bar = [int]$Matches[1] } }
            }
            if (-not $fb -or -not $bar) { Add-Result 'SKIP' $area 'Resizable BAR (NVIDIA)' '' 'the sizes were not found in the nvidia-smi output' }
            elseif ($bar -ge [int]($fb * 0.9)) { Add-Result 'PASS' $area 'Resizable BAR (NVIDIA)' 'on' "on (BAR1 $bar MiB, video memory $fb MiB)" }
            else { Add-Result 'WARN' $area 'Resizable BAR (NVIDIA)' 'on' "off (BAR1 $bar MiB, video memory $fb MiB)" '' 'Switch on Above 4G Decoding and Re-Size BAR Support in the BIOS (CSM must be off). The driver then uses it in the games it knows to gain from it.' }
        }
    } else { Add-Result 'SKIP' $area 'Resizable BAR' '' 'checked only on NVIDIA cards (nvidia-smi); on AMD see Adrenalin > Performance > Smart Access Memory' }

    # 5. Memory: modules and speed now against the kit's rating (XMP / EXPO)
    try {
        $mods = @(Get-CimInstance -ClassName Win32_PhysicalMemory -OperationTimeoutSec 30 -ErrorAction Stop)
        if ($mods.Count -gt 0) {
            $type = [int]($mods[0].SMBIOSMemoryType)
            $tname = switch ($type) { 34 { 'DDR5' } 26 { 'DDR4' } 35 { 'LPDDR5' } 30 { 'LPDDR4' } default { "type $type" } }
            $gb = [math]::Round((($mods | Measure-Object -Property Capacity -Sum).Sum) / 1GB)
            $cur = [int](($mods | Measure-Object -Property ConfiguredClockSpeed -Minimum).Minimum)
            $rated = 0
            foreach ($m in $mods) { $rated = [math]::Max($rated, [math]::Max([int]$m.Speed, (Get-DomainOSRamRatedSpeed ([string]$m.PartNumber) $type))) }
            if ($rated -gt 0 -and $cur -gt 0 -and [math]::Abs($cur * 2 - $rated) -le 100) { $cur *= 2 }   # some boards report the clock (MHz), not the transfers
            $pn = (($mods | ForEach-Object { ([string]$_.PartNumber).Trim() } | Where-Object { $_ } | Select-Object -Unique) -join ', ')
            Add-Result 'INFO' $area 'Memory' '' ("$($mods.Count) x $([math]::Round($mods[0].Capacity / 1GB)) GB $tname ($gb GB), $cur MT/s now" + $(if ($pn) { ", $pn" } else { '' }))
            # Channels: only what the slot names say (Get-DomainOSMemoryChannel). One module on a desktop = single channel;
            # on a laptop or with soldered LPDDR memory it is often how the PC is built (INFO).
            $soldered = @(30, 35) -contains $type
            $slots = (($mods | ForEach-Object { (@(([string]$_.DeviceLocator).Trim(), ([string]$_.BankLabel).Trim()) | Where-Object { $_ }) -join ' / ' }) -join ', ')
            $chans = @($mods | ForEach-Object { Get-DomainOSMemoryChannel $_ })
            if ($mods.Count -eq 1) {
                if ($laptop -or $soldered) { Add-Result 'INFO' $area 'Memory channels' '' "one module ($slots): single channel; on a laptop the memory is often soldered or has one slot" }
                else { Add-Result 'WARN' $area 'Memory channels' 'two channels' "one memory module ($slots): single channel" '' 'One module runs in single channel: half the memory bandwidth, lower FPS and 1% lows in games. Add a second equal module (same kit) in the slots the board manual names for two modules (usually A2 and B2).' }
            } elseif (@($chans | Where-Object { -not $_ }).Count -gt 0) {
                Add-Result 'INFO' $area 'Memory channels' '' "the slot names do not say the channel: $slots"
            } else {
                $distinct = @($chans | Select-Object -Unique)
                if ($distinct.Count -ge 2) { Add-Result 'PASS' $area 'Memory channels' 'two or more' ("$($distinct.Count) channels (" + ($distinct -join ', ') + "): $slots") }
                elseif ($soldered) { Add-Result 'INFO' $area 'Memory channels' '' "every module reports channel $($distinct[0]) (soldered memory, the names may not be exact): $slots" }
                else { Add-Result 'WARN' $area 'Memory channels' 'two channels' "$($mods.Count) modules, all on channel $($distinct[0]): $slots" '' 'All modules sit on one channel: single channel, half the memory bandwidth. Move them to the slots the board manual names for two modules (usually A2 and B2, one module per channel).' }
            }
            if ($rated -gt 0 -and $cur -gt 0 -and $cur -lt ($rated - 100)) {
                Add-Result 'WARN' $area 'Memory speed' "$rated MT/s (the kit's rating)" "$cur MT/s" '' 'The memory runs slower than the kit is sold for: usually the XMP (Intel) or EXPO (AMD) profile is off in the BIOS. After switching it on, run a memory test. If you set the lower speed yourself (some boards need it with four modules), leave it.'
            } elseif ($rated -gt 0) { Add-Result 'PASS' $area 'Memory speed' "$rated MT/s (the kit's rating)" "$cur MT/s" }
            else { Add-Result 'SKIP' $area 'Memory speed against the rating' '' 'the kit''s rated speed is not known (the part number does not say it)' }
        }
    } catch { Add-Result 'WARN' $area 'Memory' '' "cannot be read: $($_.Exception.Message)" }

    # 6. Hardware-accelerated GPU scheduling really in use: asked from the graphics driver itself (D3DKMTQueryAdapterInfo,
    # KMTQAITYPE_WDDM_2_7_CAPS = 70: HwSchSupported, HwSchEnabled). The registry value HwSchMode = 2 (checked above) is
    # only the request; this says whether the card and driver took it (after a restart).
    try {
        if (-not ('DomainOS.Hags' -as [type])) {
            Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
namespace DomainOS {
  public static class Hags {
    [StructLayout(LayoutKind.Sequential)] struct ENUM2 { public uint NumAdapters; public IntPtr pAdapters; }
    [StructLayout(LayoutKind.Sequential)] struct INFO { public uint hAdapter; public uint LuidLow; public int LuidHigh; public uint NumOfSources; public int bPrecise; }
    [StructLayout(LayoutKind.Sequential)] struct QUERY { public uint hAdapter; public int Type; public IntPtr pData; public uint Size; }
    [StructLayout(LayoutKind.Sequential)] struct CLOSE { public uint hAdapter; }
    [DllImport("gdi32.dll")] static extern int D3DKMTEnumAdapters2(ref ENUM2 p);
    [DllImport("gdi32.dll")] static extern int D3DKMTQueryAdapterInfo(ref QUERY p);
    [DllImport("gdi32.dll")] static extern int D3DKMTCloseAdapter(ref CLOSE p);
    // name|caps per adapter; caps = -1 when the driver does not answer (older than WDDM 2.7)
    public static string[] Read() {
      var e = new ENUM2();
      if (D3DKMTEnumAdapters2(ref e) != 0 || e.NumAdapters == 0) return new string[0];
      int sz = Marshal.SizeOf(typeof(INFO));
      e.pAdapters = Marshal.AllocHGlobal(sz * (int)e.NumAdapters);
      var res = new System.Collections.Generic.List<string>();
      try {
        if (D3DKMTEnumAdapters2(ref e) != 0) return new string[0];
        for (int i = 0; i < e.NumAdapters; i++) {
          var a = (INFO)Marshal.PtrToStructure(new IntPtr(e.pAdapters.ToInt64() + i * sz), typeof(INFO));
          string name = "";
          IntPtr reg = Marshal.AllocHGlobal(4 * 260 * 2);
          try {
            var q = new QUERY { hAdapter = a.hAdapter, Type = 8, pData = reg, Size = 4 * 260 * 2 };
            if (D3DKMTQueryAdapterInfo(ref q) == 0) name = Marshal.PtrToStringUni(reg);
          } finally { Marshal.FreeHGlobal(reg); }
          IntPtr caps = Marshal.AllocHGlobal(4);
          int v = -1;
          try {
            Marshal.WriteInt32(caps, 0);
            var q = new QUERY { hAdapter = a.hAdapter, Type = 70, pData = caps, Size = 4 };
            if (D3DKMTQueryAdapterInfo(ref q) == 0) v = Marshal.ReadInt32(caps);
          } finally { Marshal.FreeHGlobal(caps); }
          var c = new CLOSE { hAdapter = a.hAdapter }; D3DKMTCloseAdapter(ref c);
          res.Add(name + "|" + v);
        }
      } finally { Marshal.FreeHGlobal(e.pAdapters); }
      return res.ToArray();
    }
  }
}
'@ -ErrorAction Stop
        }
        $seen = 0
        $asked = (Read-RegValue $hklm 'SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode').Data -eq 2
        $lines = @([DomainOS.Hags]::Read())
        $any = @($lines | Where-Object { [int]($_ -split '\|', 2)[1] -ge 0 -and ([int]($_ -split '\|', 2)[1] -band 2) }).Count -gt 0
        foreach ($line in $lines) {
            $name, $v = $line -split '\|', 2; $v = [int]$v
            if (-not $name -or $name -match 'Basic Render|Basic Display') { continue }
            $seen++
            if ($v -lt 0) { Add-Result 'SKIP' $area "Hardware-accelerated GPU scheduling: $name" '' 'the driver does not report it (older than WDDM 2.7)'; continue }
            $sup = ($v -band 1) -ne 0; $on = ($v -band 2) -ne 0
            if ($on) { Add-Result 'PASS' $area "Hardware-accelerated GPU scheduling: $name" 'on' 'on (the driver uses it)' }
            # (a second, built-in graphics unit may stay without it while the card uses it)
            elseif ($sup -and ($any -or -not $asked)) { Add-Result 'INFO' $area "Hardware-accelerated GPU scheduling: $name" '' 'supported, not in use' }
            elseif ($sup) { Add-Result 'WARN' $area "Hardware-accelerated GPU scheduling: $name" 'on' 'supported but off' '' 'Domain OS asks for it (HwSchMode = 2) and it starts after a restart. Still off after one: Settings > System > Display > Graphics > Advanced graphics settings, switch it on, restart; an old graphics driver can also refuse it.' }
            else { Add-Result 'INFO' $area "Hardware-accelerated GPU scheduling: $name" '' 'not supported by this card or driver (needs NVIDIA GTX 10 or newer, AMD RX 5000 or newer, Intel Arc and a current driver)' }
        }
        if ($seen -eq 0) { Add-Result 'SKIP' $area 'Hardware-accelerated GPU scheduling' '' 'no graphics adapter answered' }
    } catch { Add-Result 'SKIP' $area 'Hardware-accelerated GPU scheduling' '' "cannot be read: $($_.Exception.Message)" }

    # 7. Internet over Wi-Fi or cable (the route the PC uses to the internet)
    try {
        $rt = @(Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction Stop | Sort-Object { $_.RouteMetric + $_.InterfaceMetric }) | Select-Object -First 1
        if ($rt) {
            $ad = Get-NetAdapter -InterfaceIndex $rt.ifIndex -ErrorAction Stop
            if ([string]$ad.PhysicalMediaType -match '802\.11' -or [string]$ad.NdisPhysicalMedium -eq '9') { Add-Result 'INFO' $area 'Internet connection' '' "Wi-Fi ($($ad.InterfaceDescription)): the ping is less even than over a cable" }
            else { Add-Result 'PASS' $area 'Internet connection' 'cable' "$($ad.InterfaceDescription)" }
        } else { Add-Result 'INFO' $area 'Internet connection' '' 'no default route (offline)' }
    } catch { Add-Result 'SKIP' $area 'Internet connection' '' "cannot be read: $($_.Exception.Message)" }

    # 8. The monitor on the processor's built-in graphics while a graphics card is in the PC. Win32_VideoController fills
    # CurrentHorizontalResolution only for an adapter that drives a display. A laptop's built-in screen runs through the
    # built-in graphics by design (hybrid graphics: Optimus and the like), so a laptop gets INFO, never WARN.
    try {
        $vcs = @(Get-CimInstance -ClassName Win32_VideoController -OperationTimeoutSec 15 -ErrorAction Stop | Where-Object { ([string]$_.PNPDeviceID) -like 'PCI\*' })
        $ig = @($vcs | Where-Object { (Get-DomainOSGpuKind ([string]$_.Name) ([string]$_.PNPDeviceID)) -eq 'integrated' })
        $dg = @($vcs | Where-Object { (Get-DomainOSGpuKind ([string]$_.Name) ([string]$_.PNPDeviceID)) -eq 'discrete' })
        $igOn = @($ig | Where-Object { [int]$_.CurrentHorizontalResolution -gt 0 })
        $dgOn = @($dg | Where-Object { [int]$_.CurrentHorizontalResolution -gt 0 })
        $names = { param($l) (@($l | ForEach-Object { ([string]$_.Name).Trim() } | Select-Object -Unique) -join ', ') }
        if ($dg.Count -eq 0) { Add-Result 'SKIP' $area 'Monitor connection' '' 'no separate graphics card recognized (built-in graphics only)' }
        elseif ($igOn.Count -eq 0 -and $dgOn.Count -gt 0) { Add-Result 'PASS' $area 'Monitor connection' 'graphics card' ('on the graphics card (' + (& $names $dgOn) + ')') }
        elseif ($igOn.Count -eq 0) { Add-Result 'INFO' $area 'Monitor connection' '' 'cannot be decided: no graphics adapter reports a display mode' }
        elseif ($laptop) { Add-Result 'INFO' $area 'Monitor connection' '' ('laptop: the built-in screen runs through the built-in graphics (' + (& $names $igOn) + ') by design, the card renders the game. For an external monitor use a port wired to the card (see the maker''s manual) or the card-only / MUX mode in the maker''s app') }
        elseif ($dgOn.Count -gt 0) { Add-Result 'INFO' $area 'Monitor connection' '' ('a display on the built-in graphics (' + (& $names $igOn) + ') and one on the card (' + (& $names $dgOn) + '): play on the monitor connected to the card') }
        else { Add-Result 'WARN' $area 'Monitor connection' 'graphics card' ('on the built-in graphics (' + (& $names $igOn) + '); the card (' + (& $names $dg) + ') drives no display') '' 'Connect the monitor to the graphics card''s outputs (the ports on the card itself, lower at the back of the case), not to the board''s ports next to USB. Through the built-in graphics every frame is copied over from the card: more latency, lower FPS, and some refresh rates are not offered.' }
    } catch { Add-Result 'SKIP' $area 'Monitor connection' '' "cannot be read: $($_.Exception.Message)" }

    # 9. Laptop power (only with a battery): on battery now, Energy saver (battery saver), and the Windows power mode
    # (Settings > System > Power & battery). The power mode is the overlay scheme of the Balanced plan, kept in
    # HKLM\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes (ActiveOverlayAcPowerScheme plugged in,
    # ActiveOverlayDcPowerScheme on battery): 961cc777-... Best power efficiency, 00000000-... Balanced, ded574b5-... Best
    # performance. It applies only while the Balanced plan is active.
    if ($battery.Count -gt 0) {
        try {
            $ps = Get-DomainOSPowerState
            $pkey = 'SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes'
            $plan = [string](Read-RegValue $hklm $pkey 'ActivePowerScheme').Data
            $ac = [string](Read-RegValue $hklm $pkey 'ActiveOverlayAcPowerScheme').Data
            $dc = [string](Read-RegValue $hklm $pkey 'ActiveOverlayDcPowerScheme').Data
            $eff = '961cc777-2547-4f9d-8174-7d86181b8a7a'
            $mode = { param($g) switch ($g) { '961cc777-2547-4f9d-8174-7d86181b8a7a' { 'Best power efficiency' } 'ded574b5-45a0-4f42-8737-46345c09c238' { 'Best performance' } '00000000-0000-0000-0000-000000000000' { 'Balanced' } '' { 'not set' } default { "unknown ($g)" } } }
            $balanced = $plan -eq '381b4222-f694-41f0-9685-ff5bb260df2e'
            $bad = New-Object System.Collections.Generic.List[string]
            if ($ps.Saver -eq $true) { $bad.Add('Energy saver (battery saver) is on') }
            if ($balanced -and $ac -eq $eff) { $bad.Add('power mode plugged in: Best power efficiency') }
            if ($balanced -and $dc -eq $eff -and $ps.OnBattery -eq $true) { $bad.Add('power mode on battery: Best power efficiency') }
            $state = "power mode plugged in: $(& $mode $ac), on battery: $(& $mode $dc)" + $(if ($plan -and -not $balanced) { ' (the power mode applies to the Balanced plan only; another plan is active)' } else { '' }) +
                ', Energy saver: ' + $(if ($null -eq $ps.Saver) { 'not known' } elseif ($ps.Saver) { 'on' } else { 'off' })
            if ($bad.Count -gt 0) { Add-Result 'WARN' $area 'Laptop power mode' 'not power saving' ($bad -join '; ') '' 'Settings > System > Power & battery: Power mode Best performance (or Balanced) when plugged in, and Energy saver off while you play. Best power efficiency and Energy saver lower the processor and graphics clocks.' }
            elseif (-not $plan -or $null -eq $ps.Saver) { Add-Result 'INFO' $area 'Laptop power mode' '' "not fully readable: $state" }
            else { Add-Result 'PASS' $area 'Laptop power mode' 'not power saving' $state }
            if ($ps.OnBattery -eq $true) { Add-Result 'INFO' $area 'Power source' '' 'checked on battery: plug in for games (on battery Windows and the laptop''s firmware lower the clocks)' }
        } catch { Add-Result 'SKIP' $area 'Laptop power mode' '' "cannot be read: $($_.Exception.Message)" }
    }

    # 10. Processor slowdowns: Kernel-Processor-Power ID 37 ("The speed of processor N in group G is being limited by system
    # firmware"), written when the firmware holds the processor below its full speed (heat, a power limit). Only 37 is
    # counted: 55 lists the processor's power management features at start and 35 says they are off because of a
    # firmware problem; neither is a slowdown. Windows writes 37 for each processor at once, so reports are counted per
    # minute; a few can come at start. More than 3 reports in 7 days = WARN.
    try {
        $ev = @(Get-Events @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Processor-Power'; Id = 37; StartTime = $since } 2000)
        if ($ev.Count -eq 0) { Add-Result 'PASS' $area 'Processor slowdowns by firmware (7 days)' 'none' 'none' }
        else {
            $times = @($ev | ForEach-Object { $_.TimeCreated.ToString('yyyy-MM-dd HH:mm') } | Select-Object -Unique)
            $last = ($ev | Sort-Object TimeCreated -Descending | Select-Object -First 1).TimeCreated.ToString('yyyy-MM-dd HH:mm')
            $txt = "$($times.Count) reports ($($ev.Count) events, ID 37), last $last"
            if ($times.Count -gt 3) { Add-Result 'WARN' $area 'Processor slowdowns by firmware (7 days)' 'none' $txt '' 'Windows recorded that the firmware held the processor below its full speed. Check cooling (temperatures under load, cooler mount, paste, airflow) and the BIOS power limits (Intel PL1/PL2, AMD PPT/TDC/EDC or Eco mode; on a laptop the maker''s quiet or battery mode).' }
            else { Add-Result 'INFO' $area 'Processor slowdowns by firmware (7 days)' '' "${txt}: a few at start are normal" }
        }
    } catch { Add-Result 'SKIP' $area 'Processor slowdowns by firmware' '' "cannot be read: $($_.Exception.Message)" }

    # 11. Graphics card slowdowns from its own temperature limit (NVIDIA only, nvidia-smi -q -d PERFORMANCE): "Clocks Event
    # Reasons Counters" > "HW Thermal Slowdown", microseconds the card spent slowed down by its hardware temperature limit
    # since the driver started. Older drivers have no counters: SKIP. Other makers' tools are never called.
    if (Test-Path -LiteralPath $smi) {
        $r = Invoke-Tool $smi '-q -d PERFORMANCE' 30
        if ($r.TimedOut -or $r.ExitCode -ne 0) { Add-Result 'SKIP' $area 'Graphics card thermal slowdown (NVIDIA)' '' 'nvidia-smi gave no answer' }
        else {
            $in = $false; $us = New-Object System.Collections.Generic.List[long]
            foreach ($line in ($r.Output -split "`n")) {
                if ($line -match '^\s*Clocks?\s+(Event|Throttle)\s+Reasons\s+Counters') { $in = $true; continue }
                if ($line -match '^\s*Clocks?\s+(Event|Throttle)\s+Reasons\s*$' -or $line -match '^GPU ') { $in = $false }
                if ($in -and $line -match '^\s*HW Thermal Slowdown\s*:\s*(\d+)\s*us') { $us.Add([long]$Matches[1]) }
            }
            $sum = [long]0; foreach ($u in $us) { $sum += $u }
            if ($us.Count -eq 0) { Add-Result 'SKIP' $area 'Graphics card thermal slowdown (NVIDIA)' '' 'this driver reports no slowdown counters' }
            elseif ($sum -gt 0) { Add-Result 'INFO' $area 'Graphics card thermal slowdown (NVIDIA)' '' ("HW Thermal Slowdown $([math]::Round($sum / 1000000, 1)) s since the driver started: the card hit its hardware temperature limit; check its cooling (fans, dust, case airflow)") }
            else { Add-Result 'PASS' $area 'Graphics card thermal slowdown (NVIDIA)' '0' 'HW Thermal Slowdown 0 us since the driver started' }
        }
    }
}

# ======================================================================================================================
# Run
# ======================================================================================================================
$started = Get-Date
if (-not $AfterInstall) {
    Write-Host 'Check Domain OS - reads only, changes nothing.' -ForegroundColor Cyan
}
if (-not $isAdmin) { Add-Result 'FAIL' 'Domain OS' 'Administrator rights' 'yes' 'no' '' 'Run the check from Domain OS Setup (it runs as administrator).' }

if ($AfterInstall) {
    # The manifest must belong to these task files and this version (a stale expected.json would check the wrong things).
    if ($manifest) {
        $conf = Join-Path $here '..\playbook.conf'
        if (Test-Path -LiteralPath $conf) {
            $v = ''; if ((Get-Content -Raw -Encoding UTF8 -LiteralPath $conf) -match '<Version>([^<]+)</Version>') { $v = $Matches[1] }
            if ($v -ne [string]$manifest.version) { Add-Result 'FAIL' 'Domain OS' 'expected.json belongs to this playbook' $v ([string]$manifest.version) '' 'A broken build: expected.json was not generated (tools/gen-expected.py).' }
        }
        foreach ($p in $manifest.taskFiles.PSObject.Properties) {
            $f = Join-Path $here ('..\Configuration\' + ($p.Name -replace '/', '\'))
            if (-not (Test-Path -LiteralPath $f)) { continue }
            if ((Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash -ne [string]$p.Value) { Add-Result 'FAIL' 'Domain OS' "expected.json matches $($p.Name)" 'the same file' 'the task file was changed after expected.json was generated' '' 'A broken build: run tools/gen-expected.py (build.sh does) and build again.' }
        }
    }
    if (-not $script:OptionsKnown) { Add-Result 'FAIL' 'Domain OS' 'Chosen options recorded (HKLM\SOFTWARE\Domain OS\Options)' 'there' 'not there' '' 'Tasks\options.yml did not run.' }
    if (-not $script:UserHive) { Add-Result 'WARN' 'Domain OS' 'Signed-in user registry' 'readable' 'not found' '' 'Per-user values are not checked.' }
    Test-ExpectedState
} else {
    Write-Section 'Domain OS'
    Test-InstallRecord
    if ($script:OnPc) {
        Write-Section 'Expected changes'
        Test-ExpectedState
    } else { Add-Result 'SKIP' 'Expected changes' 'The changes of the playbook' '' 'Domain OS is not applied on this PC (or was undone): nothing to compare' }
    Write-Section 'Data folder and Undo'
    Test-DataFolder
    Test-UndoReadiness
    Test-DomainOSTasks
    Write-Section 'Security'
    Test-Defender
    Write-Section 'Third-party tweaks'
    Test-TweakLeftovers
    Test-Notes
    Write-Section 'Hardware and stability'
    Test-Hardware
    Test-StabilityTraces
    Test-UsbDropouts
    Write-Section 'Windows health'
    Test-WindowsHealth
}

# ---- report ------------------------------------------------------------------------------------------------------------
$count = @{}
foreach ($s in 'PASS', 'INFO', 'SKIP', 'WARN', 'FAIL') { $count[$s] = @($script:Results | Where-Object { $_.Status -eq $s }).Count }
function Format-Result($r) {
    $t = '{0,-4}  {1}' -f $r.Status, $r.What
    if ($r.Expected -or $r.Actual) {
        if ($r.Expected) { $t += " | expected: $($r.Expected)" }
        $t += " | found: $($r.Actual)"
    }
    if ($r.Source) { $t += " | $($r.Source)" }
    return $t
}
$summary = "Result: $($count.FAIL) FAIL, $($count.WARN) WARN, $($count.PASS) PASS, $($count.SKIP) SKIP, $($count.INFO) INFO"
$head = @(
    "Domain OS check, $($started.ToString('yyyy-MM-dd HH:mm:ss'))$(if ($AfterInstall) { ' (after install)' } else { '' })",
    "Computer: $env:COMPUTERNAME, Windows $displayVersion build $build.$ubr, $edition",
    "Domain OS: $(if ($manifest) { $manifest.version } else { '?' }) (applied last: $($history.Version) $($history.When), state: $($history.State))",
    "Per-user values read from: $(if ($userHiveName) { $userHiveName } else { 'none' })",
    "Options: $(if ($script:OptionsKnown) { (@($script:Selected) | Sort-Object) -join ', ' } else { 'not recorded' })",
    $summary, '')
$body = New-Object System.Collections.Generic.List[string]
foreach ($area in @($script:Results | ForEach-Object { $_.Area } | Select-Object -Unique)) {
    $body.Add("== $area")
    # Problems first, then the rest.
    foreach ($s in 'FAIL', 'WARN', 'INFO', 'PASS', 'SKIP') {
        foreach ($r in @($script:Results | Where-Object { $_.Area -eq $area -and $_.Status -eq $s })) {
            $body.Add((Format-Result $r))
            if ($r.Advice -and ($s -eq 'FAIL' -or $s -eq 'WARN')) { $body.Add("      -> $($r.Advice)") }
        }
    }
    $body.Add('')
}
if ($script:Notes.Count -gt 0) { $body.Add('== Notes'); foreach ($n in $script:Notes) { $body.Add($n) }; $body.Add('') }

if ($Json) {
    # For Domain OS Setup: the counts and every result, as data (the text report stays as it is).
    try {
        $doc = [ordered]@{ version = $(if ($manifest) { [string]$manifest.version } else { '' }); started = $started.ToString('s')
            count = [ordered]@{ FAIL = $count.FAIL; WARN = $count.WARN; PASS = $count.PASS; SKIP = $count.SKIP; INFO = $count.INFO }
            results = @($script:Results | ForEach-Object { [ordered]@{ status = $_.Status; area = $_.Area; what = $_.What; expected = $_.Expected; actual = $_.Actual; advice = $_.Advice } }) }
        [IO.File]::WriteAllText($Json, ($doc | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding $false))
    } catch { Write-Host "The JSON report could not be written: $($_.Exception.Message)" }
}

if ($AfterInstall) {
    # One line per problem on the console (AME Wizard keeps it in its log), the full list in check.log.
    foreach ($r in @($script:Results | Where-Object { $_.Status -eq 'FAIL' })) { Write-Host (Format-Result $r) }
    foreach ($r in @($script:Results | Where-Object { $_.Status -eq 'WARN' })) { Write-Host (Format-Result $r) }
    Write-Host $summary
    try {
        New-Item -ItemType Directory -Force -Path $logDir | Out-Null
        Add-Content -LiteralPath (Join-Path $logDir 'check.log') -Value (@('----------------------------------------------------------------') + $head + $body) -Encoding UTF8
        Write-Host "Report: $(Join-Path $logDir 'check.log')"
    } catch { Write-Host "check.log could not be written: $($_.Exception.Message)" }
    if ($count.FAIL -gt 0) { exit 1 }
    exit 0
}

Write-Host ''
Write-Host '================ Summary ================' -ForegroundColor Cyan
foreach ($r in @($script:Results | Where-Object { $_.Status -eq 'FAIL' })) { Write-Host (Format-Result $r) -ForegroundColor Red; if ($r.Advice) { Write-Host "      -> $($r.Advice)" } }
foreach ($r in @($script:Results | Where-Object { $_.Status -eq 'WARN' })) { Write-Host (Format-Result $r) -ForegroundColor Yellow; if ($r.Advice) { Write-Host "      -> $($r.Advice)" } }
$color = if ($count.FAIL -gt 0) { 'Red' } elseif ($count.WARN -gt 0) { 'Yellow' } else { 'Green' }
Write-Host $summary -ForegroundColor $color
$desktop = [Environment]::GetFolderPath('Desktop')
if (-not $desktop -or -not (Test-Path -LiteralPath $desktop)) { $desktop = [Environment]::GetFolderPath('CommonDesktopDirectory') }
$reportFile = Join-Path $desktop ('Domain OS check {0}.txt' -f $started.ToString('yyyy-MM-dd HHmm'))
try {
    Set-Content -LiteralPath $reportFile -Value ($head + $body) -Encoding UTF8
    Write-Host "Full report (every PASS too): $reportFile"
} catch { Write-Host "The report file could not be written: $($_.Exception.Message)" }
if (-not $NoPause) { [void](Read-Host 'Press Enter to close') }
if ($count.FAIL -gt 0) { exit 1 }
exit 0
