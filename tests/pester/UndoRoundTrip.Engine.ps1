<#
  The engine of UndoRoundTrip.Tests.ps1 (not a test file itself): random seeded starting states over exactly the
  items the playbook's task files touch, and the cycle
      Save-State.ps1 -> the task files' changes (expected.json) -> [second install] -> [user changes] -> Undo-DomainOS.ps1
  run with the real scripts in the sandbox of Harness.ps1 (dot-source Harness.ps1 first). Invoke-DosPropCases runs a
  range of case seeds in its own sandbox and returns the failures per property; the test file runs several ranges in
  parallel background jobs (each its own process, sandbox and fake registry).

  The expected result of Undo, from the state before the install (O) and the state just before Undo (P), is what
  Undo-DomainOS.ps1 and the README promise:
    - every registry value of the task files: as in O (value, type, existence; a deleted key is created again), also when
      the user changed or deleted it after the install ("Undo still returns the original state"); a value that could not
      be read when the state was saved: left as in P;
    - service start types: as in O while the service is still installed (an uninstalled one cannot come back); a
      service that was running and whose start type is put back is started again;
    - scheduled tasks: enabled / disabled as in O while the task exists;
    - the Deprovisioned marks of the task files that were not there in O (2.5.11) and (when it was not there in O) the
      classic-menu key are deleted; under an existing classic-menu key the default value of InprocServer32 is as in O;
    - the CrossDeviceResume switch key goes when nothing but Windows' TelemetryFlags is left in it (2.5.11);
    - after a complete Undo HKLM\SOFTWARE\Domain OS is gone and the task that deletes the folders is there (2.5.3);
    - a state that names things outside the allow-list (planted) is NOT complete (2.5.11): exit 1, the state and Domain
      OS' own key stay;
    - everything else (neighbour values, keys, items the state names but the allow-list does not): as in P.
  Values are compared as the registry stores them (Format-PropValue). Windows PowerShell 5.1 syntax.
#>

$global:DosProp = @{
    Desktop    = ($PSVersionTable.PSEdition -eq 'Desktop')
    Kinds      = @('String', 'ExpandString', 'DWord', 'QWord', 'MultiString', 'Binary')
    ClassicKey = 'HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
    OptionsKey = 'HKLM\SOFTWARE\Domain OS\Options'
    StdUser    = 'S-1-5-21-1-2-3-1002'   # a standard account (not an administrator)
    Props      = @('save', 'roundtrip', 'outside', 'idempotent', 'secondInstall', 'refused', 'crash')
}
$global:DosProp.Dir = $PSScriptRoot

# ---- the universe: exactly what the task files touch ----------------------------------------------------------
function global:Initialize-PropUniverse([string]$TasksDir, [string]$ExpectedJson) {
    $items = @(. { param($t) . (Join-Path $global:DosPlaybook 'Executables\DomainOS-Common.ps1'); Get-DomainOSPlaybookItems $t } $TasksDir)
    $allow = @(. { param($t) . (Join-Path $global:DosPlaybook 'Executables\DomainOS-Common.ps1'); New-DomainOSAllowListLines $t } $TasksDir)
    $man = @((Get-Content -LiteralPath $ExpectedJson -Raw -Encoding UTF8 | ConvertFrom-Json).items)
    $u = [pscustomobject]@{ Reg = New-Object System.Collections.Generic.List[object]; Svc = New-Object System.Collections.Generic.List[object]
        Tasks = New-Object System.Collections.Generic.List[string]; Keys = @(); ByKey = @{}; Manifest = $man; Allow = @{}; DeproKeys = @(); DeletedKeys = @(); Options = @(); Unsaved = @() }
    foreach ($l in $allow) { $u.Allow[$l] = $true }
    $seen = @{}
    foreach ($i in $items) {
        switch ($i.kind) {
            'R' {
                $id = "$($i.path)|$($i.name)".ToLower(); if ($seen[$id]) { continue }; $seen[$id] = $true
                $m = $man | Where-Object { $_.kind -eq 'registryValue' -and $_.path -eq $i.path -and $_.value -eq $i.name } | Select-Object -First 1
                $kind = 'DWord'; $data = 0
                if ($m) {
                    switch ([string]$m.type) {
                        'REG_DWORD' { $kind = 'DWord'; $data = [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$m.data), 0) }
                        'REG_SZ' { $kind = 'String'; $data = [string]$m.data }
                        'REG_EXPAND_SZ' { $kind = 'ExpandString'; $data = [string]$m.data }
                        'REG_QWORD' { $kind = 'QWord'; $data = [BitConverter]::ToInt64([BitConverter]::GetBytes([uint64]$m.data), 0) }
                        default { throw "expected.json: value type $($m.type) not modelled by this test ($($i.path)\$($i.name)): extend New-PropValue" }
                    }
                }
                $u.Reg.Add([pscustomobject]@{ Path = $i.path; Name = $i.name; Key = $i.path.ToLower(); PbKind = $kind; PbData = $data })
            }
            'S' { if (-not $seen["S|$($i.name)".ToLower()]) { $seen["S|$($i.name)".ToLower()] = $true; $u.Svc.Add([pscustomobject]@{ Name = $i.name }) } }
            'T' { if (-not $seen["T|$($i.path)".ToLower()]) { $seen["T|$($i.path)".ToLower()] = $true; $u.Tasks.Add($i.path) } }
        }
    }
    $u.Keys = @($u.Reg | ForEach-Object { $_.Path } | Sort-Object -Unique)
    foreach ($r in $u.Reg) { if (-not $u.ByKey[$r.Key]) { $u.ByKey[$r.Key] = New-Object System.Collections.Generic.List[object] }; $u.ByKey[$r.Key].Add($r) }
    $u.DeproKeys = @($man | Where-Object { $_.kind -eq 'registryKey' -and $_.operation -eq 'add' } | ForEach-Object { [string]$_.path } | Sort-Object -Unique)
    $u.DeletedKeys = @($man | Where-Object { $_.kind -eq 'registryKey' -and $_.operation -eq 'delete' } | ForEach-Object { [string]$_.path } | Sort-Object -Unique)
    $u.Options = @($man | ForEach-Object { ([string]$_.option).TrimStart('!') } | Where-Object { $_ } | Sort-Object -Unique)
    # values the task files write that are not saved for Undo (documented special cases are checked separately)
    $u.Unsaved = @($man | Where-Object { $_.kind -eq 'registryValue' -and -not $seen["$($_.path)|$($_.value)".ToLower()] } | ForEach-Object { "$($_.path)|$($_.value)" })
    return $u
}

# ---- seeded random helpers ------------------------------------------------------------------------------------
function global:Get-PropPick($Rng, [object[]]$Choices, [int[]]$Weights) {
    $sum = 0; foreach ($w in $Weights) { $sum += $w }
    $x = $Rng.Next($sum)
    for ($i = 0; $i -lt $Choices.Count; $i++) { if ($x -lt $Weights[$i]) { return $Choices[$i] }; $x -= $Weights[$i] }
    return $Choices[$Choices.Count - 1]
}
function global:Test-PropChance($Rng, [double]$P) { return $Rng.NextDouble() -lt $P }
function global:New-PropString($Rng, [string]$Flavor) {
    switch ($Flavor) {
        'empty' { return '' }
        'long' {
            # 2 000 - 32 000 characters: a random printable block repeated (a loop per character is too slow here)
            $n = 2000 + $Rng.Next(30000); $b = New-Object 'char[]' 97
            for ($i = 0; $i -lt $b.Length; $i++) { $b[$i] = [char](32 + $Rng.Next(95)) }
            $block = New-Object string (, $b)
            return ($block * [int][Math]::Ceiling($n / $block.Length)).Substring(0, $n)
        }
        'unusual' {
            $pool = @(
                ('Ünïcödé ' + [char]0x041F + [char]0x0440 + [char]0x0438 + [char]0x0432 + [char]0x0435 + [char]0x0442),   # Latin-1 + Cyrillic
                ([string][char]0x4E2D + [char]0x6587 + ' ' + [char]::ConvertFromUtf32(0x1F600)),                           # CJK + emoji (surrogate pair)
                'quote " and apostrophe '' and backslash \ and \\server\share',
                ('line1' + [char]13 + [char]10 + 'line2' + [char]9 + 'tab'),
                ('ctrl' + [char]1 + [char]31 + 'chars'),
                '<tag attr="x">&amp;</tag>', '%SystemRoot%\System32\x.dll', '$env:USERNAME $(Get-Date) `n',
                '  leading and trailing spaces  ', '0', '007', '0x10', '1e5', '-1', 'true', 'null', '[1,2]', '{"a":1}',
                'C:\Program Files (x86)\Some App\app.exe', ([string][char]0x200B + 'zero width'), ([string][char]0xFEFF + 'bom'))
            if ($global:DosProp.Desktop) { $pool += @('2026-01-01T00:00:00', '2025-12-31T23:59:59.1234567+03:00') }
            return [string]$pool[$Rng.Next($pool.Count)]
        }
        default { $n = 1 + $Rng.Next(12); $s = ''; for ($i = 0; $i -lt $n; $i++) { $s += [char](97 + $Rng.Next(26)) }; return $s }
    }
}
# A random registry value of the given kind (data typed as the real registry returns it).
function global:New-PropValue($Rng, [string]$Kind) {
    switch ($Kind) {
        'DWord' { $d = Get-PropPick $Rng @(0, 1, 2, -1, [int]::MaxValue, [int]::MinValue, 'r') @(2, 2, 1, 1, 1, 1, 4); if ($d -eq 'r') { $d = $Rng.Next([int]::MinValue, [int]::MaxValue) }; return @{ kind = 'DWord'; data = [int]$d } }
        'QWord' { $d = Get-PropPick $Rng @(0, 1, [long]::MaxValue, [long]::MinValue, 'r') @(2, 1, 1, 1, 4); if ($d -eq 'r') { $b = New-Object byte[] 8; $Rng.NextBytes($b); $d = [BitConverter]::ToInt64($b, 0) }; return @{ kind = 'QWord'; data = [long]$d } }
        'String' { return @{ kind = 'String'; data = [string](New-PropString $Rng (Get-PropPick $Rng @('plain', 'empty', 'long', 'unusual') @(4, 2, 1, 3))) } }
        'ExpandString' { return @{ kind = 'ExpandString'; data = [string](Get-PropPick $Rng @('%SystemRoot%\system32\a.dll', '%USERPROFILE%\x', '', (New-PropString $Rng 'unusual')) @(2, 1, 1, 2)) } }
        'MultiString' {
            $n = Get-PropPick $Rng @(0, 1, 2, 4) @(2, 2, 2, 1)
            $a = New-Object 'string[]' $n
            for ($i = 0; $i -lt $n; $i++) { $a[$i] = [string](New-PropString $Rng (Get-PropPick $Rng @('plain', 'empty', 'unusual') @(3, 1, 2))) }
            return @{ kind = 'MultiString'; data = $a }
        }
        'Binary' { $b = New-Object byte[] (Get-PropPick $Rng @(0, 1, 4, 64) @(1, 1, 2, 1)); $Rng.NextBytes($b); return @{ kind = 'Binary'; data = $b } }
    }
    throw "kind $Kind"
}

# A random registry value for a playbook item: missing / the playbook's value / another value of the same type /
# another TYPE / empty string / very long string / unusual characters. $null = missing.
function global:New-PropItemValue($Rng, $Item) {
    $how = Get-PropPick $Rng @('missing', 'same', 'other', 'type', 'empty', 'long', 'unusual') @(20, 15, 20, 15, 6, 6, 12)
    switch ($how) {
        'missing' { return $null }
        'same' { return @{ kind = $Item.PbKind; data = $Item.PbData } }
        'other' { return (New-PropValue $Rng $Item.PbKind) }
        'type' { return (New-PropValue $Rng (Get-PropPick $Rng @($global:DosProp.Kinds | Where-Object { $_ -ne $Item.PbKind }) @(3, 1, 3, 1, 1))) }
        'empty' { return @{ kind = 'String'; data = '' } }
        'long' { return @{ kind = (Get-PropPick $Rng @('String', 'ExpandString') @(3, 1)); data = (New-PropString $Rng 'long') } }
        'unusual' {
            $k = Get-PropPick $Rng @('String', 'ExpandString', 'MultiString') @(4, 1, 1)
            if ($k -eq 'MultiString') { return @{ kind = $k; data = [string[]]@((New-PropString $Rng 'unusual'), '', (New-PropString $Rng 'unusual')) } }
            return @{ kind = $k; data = [string](New-PropString $Rng 'unusual') }
        }
    }
}
function global:Set-PropRaw([string]$Path, [string]$Name, $V) {
    $was = $global:DosAsSystem; $global:DosAsSystem = $true
    try { Set-DosRegValue $Path $Name $V.kind $V.data } finally { $global:DosAsSystem = $was }
}
function global:Remove-PropKey([string]$Path) {
    $k = (ConvertTo-DosRegPath $Path).ToLower()
    foreach ($x in @($global:DosReg.Keys)) { if ($x -eq $k -or $x.StartsWith($k + '\')) { $global:DosReg.Remove($x) } }
}

# ---- one random starting state ----------------------------------------------------------------------------------
function global:New-PropWorld($Rng, $U) {
    $c = [pscustomobject]@{ Planted = $false; Denied = @{}; Edits = New-Object System.Collections.Generic.List[string]; Notes = New-Object System.Collections.Generic.List[string] }
    Set-DosRegValue 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'CurrentBuild' 'String' '26300'
    Set-DosRegValue 'HKLM\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled' 'DWord' 1
    foreach ($key in $U.Keys) {
        $mode = Get-PropPick $Rng @('missing', 'empty', 'values') @(15, 10, 75)
        if ($mode -eq 'missing') { continue }
        New-DosRegKey $key
        if ((Test-PropChance $Rng 0.25)) { Set-PropRaw $key ('DosPropForeign' + $Rng.Next(3)) (New-PropValue $Rng (Get-PropPick $Rng $global:DosProp.Kinds @(3, 1, 3, 1, 1, 1))) }   # a neighbour Undo must not touch
        if ($mode -eq 'empty') { continue }
        foreach ($it in $U.ByKey[$key.ToLower()]) {
            $v = New-PropItemValue $Rng $it
            if ($v) { Set-PropRaw $it.Path $it.Name $v }
        }
        if ((Test-PropChance $Rng 0.006)) { $c.Denied[$key.ToLower()] = $true }   # unreadable when the state is saved
    }
    foreach ($s in $U.Svc) {
        $mode = Get-PropPick $Rng @('missing', 'start', 'nostart') @(12, 85, 3)
        if ($mode -eq 'missing') { continue }
        $key = "HKLM\SYSTEM\CurrentControlSet\Services\$($s.Name)"
        New-DosRegKey $key
        Set-DosRegValue $key 'Type' 'DWord' 16
        if ($mode -eq 'start') {
            $start = $Rng.Next(5)
            Set-DosRegValue $key 'Start' 'DWord' ([int]$start)
            $global:DosServices[$s.Name] = $(if ($start -ne 4 -and (Test-PropChance $Rng 0.5)) { 'Running' } else { 'Stopped' })
        } else { $global:DosServices[$s.Name] = 'Stopped' }
        if ((Test-PropChance $Rng 0.15)) { $global:DosRegProtected += $key.ToLower() }   # administrators may not write it (SYSTEM step)
    }
    foreach ($t in $U.Tasks) {
        $mode = Get-PropPick $Rng @('absent', 'Ready', 'Disabled') @(12, 63, 25)
        if ($mode -ne 'absent') { $global:DosTasks[$t] = @{ State = $mode; Protected = (Test-PropChance $Rng 0.15) } }
    }
    foreach ($k in $U.DeproKeys) { if ((Test-PropChance $Rng 0.1)) { New-DosRegKey $k } }
    foreach ($k in $U.DeletedKeys) { if ((Test-PropChance $Rng 0.5)) { Set-DosRegValue $k 'WuData' 'DWord' 1 } }
    $cm = Get-PropPick $Rng @('absent', 'on', 'keyonly') @(70, 22, 8)
    if ($cm -eq 'on') { Set-DosRegValue "$($global:DosProp.ClassicKey)\InprocServer32" '' 'String' '' }
    elseif ($cm -eq 'keyonly') { New-DosRegKey $global:DosProp.ClassicKey }
    $c.Notes.Add("classic menu key before: $cm")
    # things outside the allow-list that a planted state entry names
    Set-DosRegValue 'HKLM\SOFTWARE\DosPropOther' 'Run' 'String' 'mine'
    Set-DosRegValue 'HKLM\SYSTEM\CurrentControlSet\Services\WinDefend' 'Start' 'DWord' 2
    $global:DosTasks['\Microsoft\Windows\Windows Defender\Windows Defender Scheduled Scan'] = @{ State = 'Ready'; Protected = $false }
    return $c
}

# ---- the playbook's changes (as AME Wizard applies them with TrustedInstaller rights) -----------------------------
function global:Invoke-PropApply($Rng, $U, $Case) {
    $opts = @{}; foreach ($o in $U.Options) { $opts[$o] = (Test-PropChance $Rng 0.6) }
    $build = Get-PropPick $Rng @('26100', '26200', '26300') @(1, 2, 2)
    $global:DosAsSystem = $true
    try {
        foreach ($o in $U.Options) { Set-DosRegValue $global:DosProp.OptionsKey $o 'DWord' ([int]$opts[$o]) }
        foreach ($it in $U.Manifest) {
            $op = [string]$it.option
            if ($op) { $neg = $op.StartsWith('!'); $on = [bool]$opts[$op.TrimStart('!')]; if ($neg -eq $on) { continue } }
            if (@($it.builds).Count -gt 0 -and @($it.builds) -notcontains $build) { continue }
            switch ([string]$it.kind) {
                'registryValue' {
                    if ($it.operation -eq 'delete') { $vals = Get-DosRegValues $it.path; if ($vals.Contains([string]$it.value)) { $vals.Remove([string]$it.value) } }
                    else {
                        $v = switch ([string]$it.type) {
                            'REG_DWORD' { @{ kind = 'DWord'; data = [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$it.data), 0) } }
                            'REG_SZ' { @{ kind = 'String'; data = [string]$it.data } }
                            'REG_EXPAND_SZ' { @{ kind = 'ExpandString'; data = [string]$it.data } }
                            'REG_QWORD' { @{ kind = 'QWord'; data = [BitConverter]::ToInt64([BitConverter]::GetBytes([uint64]$it.data), 0) } }
                            default { throw "expected.json type $($it.type) not modelled" }
                        }
                        Set-DosRegValue $it.path ([string]$it.value) $v.kind $v.data
                    }
                }
                'registryKey' { if ($it.operation -eq 'add') { New-DosRegKey $it.path } else { Remove-PropKey $it.path } }
                'service' {
                    $key = "HKLM\SYSTEM\CurrentControlSet\Services\$($it.name)"
                    if (-not (Test-DosRegKey $key)) { continue }
                    if ($it.operation -eq 'change') { Set-DosRegValue $key 'Start' 'DWord' ([int]$it.startup) }
                    elseif ($it.operation -eq 'stop') { $global:DosServices[[string]$it.name] = 'Stopped' }
                }
                'scheduledTask' { if ($global:DosTasks.ContainsKey([string]$it.path)) { $global:DosTasks[[string]$it.path].State = $(if ($it.operation -eq 'enable') { 'Ready' } else { 'Disabled' }) } }
            }
        }
    } finally { $global:DosAsSystem = $false }
    $Case.Notes.Add("applied for build $build, options: $((@($opts.Keys | Where-Object { $opts[$_] }) | Sort-Object) -join ',')")
}

# ---- the user changes things after the install (documented: Undo still returns the ORIGINAL state) ---------------
function global:Invoke-PropUserEdits($Rng, $U, $Case) {
    $n = 1 + $Rng.Next(6)
    for ($i = 0; $i -lt $n; $i++) {
        switch (Get-PropPick $Rng @('value', 'delvalue', 'delkey', 'service', 'delservice', 'task', 'deltask', 'foreign') @(5, 3, 1, 2, 1, 2, 1, 2)) {
            'value' { $it = $U.Reg[$Rng.Next($U.Reg.Count)]; $v = New-PropValue $Rng (Get-PropPick $Rng $global:DosProp.Kinds @(3, 1, 3, 1, 1, 1)); Set-PropRaw $it.Path $it.Name $v; $Case.Edits.Add("set $($it.Path)\$($it.Name) = $($v.kind)") }
            'delvalue' { $it = $U.Reg[$Rng.Next($U.Reg.Count)]; $vals = Get-DosRegValues $it.Path; if ($vals.Contains($it.Name)) { $vals.Remove($it.Name) }; $Case.Edits.Add("deleted $($it.Path)\$($it.Name)") }
            'delkey' { $k = $U.Keys[$Rng.Next($U.Keys.Count)]; Remove-PropKey $k; $Case.Edits.Add("deleted key $k") }
            'service' {
                $s = $U.Svc[$Rng.Next($U.Svc.Count)]; $key = "HKLM\SYSTEM\CurrentControlSet\Services\$($s.Name)"
                if (Test-DosRegKey $key) { $st = $Rng.Next(5); Set-PropRaw $key 'Start' @{ kind = 'DWord'; data = [int]$st }; $Case.Edits.Add("service $($s.Name) start $st") }
            }
            'delservice' { $s = $U.Svc[$Rng.Next($U.Svc.Count)]; Remove-PropKey "HKLM\SYSTEM\CurrentControlSet\Services\$($s.Name)"; [void]$global:DosServices.Remove($s.Name); $Case.Edits.Add("service $($s.Name) uninstalled") }
            'task' { $t = $U.Tasks[$Rng.Next($U.Tasks.Count)]; if ($global:DosTasks.ContainsKey($t)) { $global:DosTasks[$t].State = $(if ($global:DosTasks[$t].State -eq 'Disabled') { 'Ready' } else { 'Disabled' }); $Case.Edits.Add("task $t toggled") } }
            'deltask' { $t = $U.Tasks[$Rng.Next($U.Tasks.Count)]; [void]$global:DosTasks.Remove($t); $Case.Edits.Add("task $t deleted") }
            'foreign' { $k = $U.Keys[$Rng.Next($U.Keys.Count)]; Set-PropRaw $k 'DosPropUserValue' (New-PropValue $Rng 'DWord'); $Case.Edits.Add("new foreign value in $k") }
        }
    }
}

# ---- snapshot of the fake world -----------------------------------------------------------------------------------
# A value as the real registry stores it: its kind plus the data converted to that kind the way PowerShell's registry
# provider converts what New-ItemProperty / Set-ItemProperty get (Undo-DomainOS.ps1 builds the data inside a switch
# statement, which unrolls arrays: a one-element MultiString / Binary arrives as a scalar, an empty one as $null,
# others as object[]; the provider turns them into string[] / byte[] again, $null into an empty value).
function global:Format-PropValue($V) {
    $d = $V.data
    try {
        switch ([string]$V.kind) {
            'DWord' { return 'DWord|' + [string][int]$d }
            'QWord' { return 'QWord|' + [string][long]$d }
            'MultiString' {
                $a = if ($null -eq $d) { @() } else { @($d) }
                $parts = @(foreach ($e in $a) { if ($null -eq $e) { 'null' } else { '{0}:{1}' -f ([string]$e).Length, [string]$e } })
                return "MultiString|n=$($a.Count)|" + ($parts -join ';')
            }
            'Binary' { $a = if ($null -eq $d) { @() } else { [byte[]]@($d) }; return "Binary|n=$($a.Count)|" + ($a -join ',') }
            default {
                if ($d -is [Array]) { return "$($V.kind)|ARRAY(n=$($d.Length))|" + ($d -join ';') }
                return "$($V.kind)|" + [string]$d
            }
        }
    } catch { return "$($V.kind)|UNCONVERTIBLE $($d.GetType().Name)|$d" }
}
function global:Get-PropSnap {
    $s = @{}
    foreach ($k in @($global:DosReg.Values)) {
        $kp = $k.path.ToLower()
        $s["K|$kp"] = 'key'
        foreach ($n in @($k.values.Keys)) { $s["V|$kp|$($n.ToLower())"] = Format-PropValue $k.values[$n] }
    }
    foreach ($t in @($global:DosTasks.Keys)) { $s["T|$($t.ToLower())"] = [string]$global:DosTasks[$t].State }
    foreach ($n in @($global:DosServices.Keys)) { $s["P|$($n.ToLower())"] = [string]$global:DosServices[$n] }
    return $s
}
function global:Get-PropFileHash([string]$Path) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($Path))) } finally { $sha.Dispose() }
}
function global:Copy-PropSnap($S) { $c = @{}; foreach ($k in $S.Keys) { $c[$k] = $S[$k] }; return $c }
# Differences "<entry>: expected X, got Y" between two snapshots (only entries that start with one of $Prefixes).
function global:Compare-PropSnap($Expected, $Actual, [string[]]$Prefixes = @('V|', 'T|', 'P|', 'K|')) {
    $out = New-Object System.Collections.Generic.List[string]
    $want = @{}; foreach ($p in $Prefixes) { $want[$p] = $true }
    $all = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($k in $Expected.Keys) { if ($want[$k.Substring(0, 2)]) { [void]$all.Add($k) } }
    foreach ($k in $Actual.Keys) { if ($want[$k.Substring(0, 2)]) { [void]$all.Add($k) } }
    foreach ($k in $all) {
        $e = $Expected[$k]; $a = $Actual[$k]
        if ($e -cne $a) {
            $es = if ($null -eq $e) { '(missing)' } elseif ($e.Length -gt 80) { $e.Substring(0, 80) + '...' } else { $e }
            $as = if ($null -eq $a) { '(missing)' } elseif ($a.Length -gt 80) { $a.Substring(0, 80) + '...' } else { $a }
            $out.Add("$k`: expected $es, got $as")
        }
    }
    return @($out | Sort-Object)
}
# Removes keys (with their sub-keys and values) from a snapshot, in one pass.
function global:Remove-PropSnapKey($S, [string[]]$Paths) {
    $set = @{}; foreach ($p in $Paths) { $set[$p.ToLower()] = $true }
    foreach ($k in @($S.Keys)) {
        if ($k[0] -eq 'T' -or $k[0] -eq 'P') { continue }
        $kp = $k.Substring(2); if ($k[0] -eq 'V') { $kp = $kp.Substring(0, $kp.LastIndexOf('|')) }
        while ($true) {
            if ($set[$kp]) { $S.Remove($k); break }
            $i = $kp.LastIndexOf('\'); if ($i -lt 0) { break }
            $kp = $kp.Substring(0, $i)
        }
    }
}

# What Undo must leave, from the state before the install ($O) and just before Undo ($P).
function global:Get-PropExpected($O, $P, $U, $Case) {
    $x = Copy-PropSnap $P
    # documented: the Deprovisioned marks go, the options record goes, the classic-menu switch key goes when it was
    # not there before; Windows Update's to-do keys the install deleted stay deleted (= as just before Undo)
    $gone = @($U.DeproKeys | Where-Object { -not $O.ContainsKey("K|$($_.ToLower())") })
    if (-not $Case.Planted) {
        $gone += 'HKLM\SOFTWARE\Domain OS'
        $x['T|\domain os cleanup after undo'] = 'Ready'
    }
    $ck = $global:DosProp.ClassicKey.ToLower()
    if (-not $O.ContainsKey("K|$ck")) { $gone += $global:DosProp.ClassicKey }
    else {
        # it was there: what the playbook writes under it must be as before (InprocServer32 default value)
        $iv = "V|$ck\inprocserver32|"
        if ($O.ContainsKey($iv)) { $x[$iv] = $O[$iv] } else { $x.Remove($iv) }
        # the subkey the install added goes with Undo (2.4.1); the parent key that was there stays
        if (-not $O.ContainsKey("K|$ck\inprocserver32")) { $gone += "$($global:DosProp.ClassicKey)\InprocServer32" }
    }
    Remove-PropSnapKey $x $gone
    foreach ($r in $U.Reg) {
        if ($Case.Denied[$r.Key]) { continue }          # unreadable when saved: left as it is
        $vk = "V|$($r.Key)|$($r.Name.ToLower())"
        if ($O.ContainsKey($vk)) {
            $x[$vk] = $O[$vk]
            # Undo creates the key again when it is gone
            $parts = $r.Key.Split('\'); for ($i = 1; $i -le $parts.Count; $i++) { $x['K|' + ($parts[0..($i - 1)] -join '\')] = 'key' }
        } else { $x.Remove($vk) }
    }
    $ov = 'hklm\system\currentcontrolset\control\featuremanagement\overrides\8\1387020943'
    if (-not $Case.Denied[$ov] -and -not $O.ContainsKey("V|$ov|enabledstate") -and @($x.Keys | Where-Object { $_.StartsWith("V|$ov|") }).Count -eq 0) { Remove-PropSnapKey $x @($ov) }
    foreach ($s in $U.Svc) {
        $key = "hklm\system\currentcontrolset\services\$($s.Name.ToLower())"
        if (-not $P.ContainsKey("K|$key")) { continue }   # uninstalled after the install: cannot come back
        $sv = "V|$key|start"
        if ($O.ContainsKey($sv) -and $P.ContainsKey($sv)) {
            $x[$sv] = $O[$sv]
            if ($O["P|$($s.Name.ToLower())"] -eq 'Running' -and $P[$sv] -ne $O[$sv]) { $x["P|$($s.Name.ToLower())"] = 'Running' }
        }
    }
    foreach ($t in $U.Tasks) {
        $tk = "T|$($t.ToLower())"
        if ($P.ContainsKey($tk) -and $O.ContainsKey($tk)) { $x[$tk] = $(if ($O[$tk] -eq 'Disabled') { 'Disabled' } else { 'Ready' }) }
    }
    return $x
}

# ---- running the cases: in this process, or split over background jobs ------------------------------------------------
# The settings from the environment: DOS_PROP_N (200), DOS_PROP_SEED (random), DOS_PROP_WORKERS (processors / 2, 1 - 6).
function global:Get-DosPropSettings {
    $n = 200; if ($env:DOS_PROP_N) { $n = [int]$env:DOS_PROP_N }
    if ($env:DOS_PROP_SEED) { $seed = [int]$env:DOS_PROP_SEED } else { $seed = Get-Random -Minimum 1 -Maximum 1000000000 }
    $w = [Math]::Max(1, [Math]::Min(6, [int][Math]::Floor([Environment]::ProcessorCount / 2)))   # ~ physical cores
    if ($env:DOS_PROP_WORKERS) { $w = [int]$env:DOS_PROP_WORKERS }
    $w = [Math]::Max(1, [Math]::Min($w, $n))
    return [pscustomobject]@{ N = $n; Seed = $seed; Workers = $w }
}
# Starts the background jobs (Workers > 1) and returns the run; Receive-DosPropRun collects it. tests/pester/run.ps1
# starts the run before the other test files, so the jobs work while they run (the test file picks it up).
function global:Start-DosPropRun($Settings) {
    $run = [pscustomobject]@{ Settings = $Settings; Jobs = @(); Watch = [Diagnostics.Stopwatch]::StartNew() }
    if ($Settings.Workers -le 1) { return $run }
    $per = [int][Math]::Ceiling($Settings.N / $Settings.Workers)
    for ($i = 0; $i -lt $Settings.Workers; $i++) {
        $first = $Settings.Seed + $i * $per; $count = [Math]::Min($per, $Settings.N - $i * $per)
        if ($count -le 0) { break }
        $run.Jobs += Start-Job -ArgumentList $global:DosProp.Dir, $first, $count -ScriptBlock {
            param($dir, $first, $count)
            . (Join-Path $dir 'Harness.ps1')
            . (Join-Path $dir 'UndoRoundTrip.Engine.ps1')
            Invoke-DosPropCases $first $count
        }
    }
    return $run
}
# Waits for the run (or runs all cases here when there are no jobs) and merges the results:
# F = property -> failures, Stats = counters, Errors = what a job wrote as errors, Seconds = wall time.
function global:Receive-DosPropRun($Run) {
    $results = @(); $errors = @()
    if ($Run.Jobs.Count -eq 0) { $results = @(Invoke-DosPropCases $Run.Settings.Seed $Run.Settings.N) }
    foreach ($j in $Run.Jobs) {
        $jerr = $null
        $results += @(Receive-Job -Job $j -Wait -ErrorAction SilentlyContinue -ErrorVariable jerr)
        if ($jerr) { $errors += @($jerr | ForEach-Object { "worker: $_" }) }
        if ($j.State -ne 'Completed') { $errors += "worker job ended as $($j.State)" }
        Remove-Job -Job $j -Force
    }
    $f = @{}; foreach ($p in $global:DosProp.Props) { $f[$p] = @() }
    $stats = @{ cases = 0 }
    foreach ($r in @($results | Where-Object { $_.DosPropResult })) {
        foreach ($p in $global:DosProp.Props) { $f[$p] += @($r.F[$p] | Where-Object { $_ }) }
        foreach ($k in $r.Stats.Keys) { if ($stats.ContainsKey($k)) { $stats[$k] += $r.Stats[$k] } else { $stats[$k] = $r.Stats[$k] } }
    }
    return [pscustomobject]@{ F = $f; Stats = $stats; Errors = $errors; Seconds = $Run.Watch.Elapsed.TotalSeconds }
}

# Runs the case seeds FirstSeed .. FirstSeed+Count-1 in a new sandbox; returns the failures per property and counters.
function global:Invoke-DosPropCases([int]$FirstSeed, [int]$Count) {
    $global:DosProp.F = @{}
    foreach ($p in $global:DosProp.Props) { $global:DosProp.F[$p] = New-Object System.Collections.Generic.List[string] }
    $global:DosProp.Stats = @{ cases = 0; edits = 0; second = 0; damaged = 0; planted = 0; leftoverKeys = 0; again = 0; denied = 0; classicKeyOnly = 0; tWorld = 0; tSave = 0; tMid = 0; tUndo = 0; tCheck = 0; tIdem = 0 }
    Reset-DosWorld
    $sb = New-DosSandbox
    $global:DosProp.Sb = $sb
    try {
        $r = Invoke-DosScript (Join-Path $sb.Exe 'Install-DomainOS.ps1') @{ Part = 'Tools' }
        if ($r.Code -ne 0) { throw "Install -Part Tools failed: $($r.Out)" }
        $u = Initialize-PropUniverse $sb.Tasks (Join-Path $sb.Exe 'expected.json')
        $global:DosProp.ItemValueKeys = New-Object 'System.Collections.Generic.HashSet[string]'
        foreach ($it in $u.Reg) { [void]$global:DosProp.ItemValueKeys.Add("V|$($it.Key)|$($it.Name.ToLower())") }
        $global:DosProp.Save = Join-Path $sb.Exe 'Save-State.ps1'
        $global:DosProp.Undo = Join-Path $env:ProgramFiles 'Domain OS/Tools/Undo-DomainOS.ps1'
        $global:DosProp.StateFile = Join-Path $sb.Undo 'state.json'
        $global:DosProp.OrigFile = Join-Path $sb.Undo 'state.original.json'

        for ($ci = 0; $ci -lt $Count; $ci++) {
            $seed = $FirstSeed + $ci
            $case = $null
            try {
                Reset-DosWorld
                Enable-DosSystemRunner
                if (Microsoft.PowerShell.Management\Test-Path -LiteralPath $global:DosProp.Sb.Data) { Microsoft.PowerShell.Management\Remove-Item -LiteralPath $global:DosProp.Sb.Data -Recurse -Force }
                $rng = New-Object System.Random $seed; $tw0 = [Diagnostics.Stopwatch]::StartNew()
                $case = New-PropWorld $rng $u
                $global:DosProp.Stats.cases++
                if ($case.Denied.Count) { $global:DosProp.Stats.denied++ }
                if ($case.Notes -contains 'classic menu key before: keyonly') { $global:DosProp.Stats.classicKeyOnly++ }
                $O = Get-PropSnap
                $tw = [Diagnostics.Stopwatch]::StartNew(); $global:DosProp.Stats.tWorld += $tw0.ElapsedMilliseconds

                # 1. save
                $global:DosRegDenied = @($case.Denied.Keys)
                $r = Invoke-DosScript $global:DosProp.Save
                $global:DosRegDenied = @()
                if ($r.Code -ne 0) { Add-PropFail 'save' $seed $case "Save-State exit $($r.Code): $($r.Out)"; continue }
                $afterSave = Get-PropSnap
                foreach ($d in (Compare-PropSnap $O $afterSave)) { Add-PropFail 'save' $seed $case "Save-State changed the system: $d" }
                $st = Get-Content -LiteralPath $global:DosProp.StateFile -Raw -Encoding UTF8 | ConvertFrom-Json
                $origHash = Get-PropFileHash $global:DosProp.OrigFile
                if ($origHash -ne (Get-PropFileHash $global:DosProp.StateFile)) { Add-PropFail 'save' $seed $case 'state.original.json differs from state.json after the first save' }
                $recorded = @{}; foreach ($e in @($st.registry)) { $recorded["$($e.path)|$($e.name)".ToLower()] = $e }
                foreach ($it in $u.Reg) {
                    $e = $recorded["$($it.Path)|$($it.Name)".ToLower()]
                    if (-not $e) { Add-PropFail 'save' $seed $case "not recorded: $($it.Path)\$($it.Name)"; continue }
                    $vk = "V|$($it.Key)|$($it.Name.ToLower())"
                    if ($case.Denied[$it.Key]) { if (-not $e.unreadable) { Add-PropFail 'save' $seed $case "unreadable value not marked unreadable: $($it.Path)\$($it.Name)" } }
                    elseif ([bool]$e.exists -ne $O.ContainsKey($vk)) { Add-PropFail 'save' $seed $case "exists=$($e.exists) recorded for $($it.Path)\$($it.Name), the value $(if ($O.ContainsKey($vk)) { 'exists' } else { 'does not exist' })" }
                }

                $global:DosProp.Stats.tSave += $tw.ElapsedMilliseconds; $tw.Restart()
                # 2. the playbook's changes
                Invoke-PropApply $rng $u $case

                # 3. a second install over the first one (newer version): the original state is kept
                if ((Test-PropChance $rng 0.25)) {
                    $global:DosProp.Stats.second++
                    if ((Test-PropChance $rng 0.5)) { Invoke-PropUserEdits $rng $u $case }
                    # 5.1 may have written an array as {"value":[...],"Count":n}; the second install writes the plain array: the same original
                    $plain = { param($j) $j -replace '"data":\{"value":(\[.*\]),"Count":\d+\}', '"data":$1' }
                    $regBefore = @($st.registry | ForEach-Object { & $plain (ConvertTo-Json -InputObject $_ -Depth 4 -Compress) })
                    $r = Invoke-DosScript $global:DosProp.Save
                    if ($r.Code -ne 0) { Add-PropFail 'secondInstall' $seed $case "second Save-State exit $($r.Code): $($r.Out)" }
                    else {
                        if ((Get-PropFileHash $global:DosProp.OrigFile) -ne $origHash) { Add-PropFail 'secondInstall' $seed $case 'state.original.json was changed by the second install' }
                        $st2 = Get-Content -LiteralPath $global:DosProp.StateFile -Raw -Encoding UTF8 | ConvertFrom-Json
                        $regAfter = @($st2.registry | ForEach-Object { & $plain (ConvertTo-Json -InputObject $_ -Depth 4 -Compress) })
                        if ($regAfter.Count -ne $regBefore.Count) { Add-PropFail 'secondInstall' $seed $case "registry entries $($regBefore.Count) -> $($regAfter.Count)" }
                        for ($i = 0; $i -lt [Math]::Min($regAfter.Count, $regBefore.Count); $i++) {
                            if ($regAfter[$i] -cne $regBefore[$i]) { Add-PropFail 'secondInstall' $seed $case "the saved original changed: $($regBefore[$i]) -> $($regAfter[$i])"; break }
                        }
                        if ($st2.saved -ne $st.saved) { Add-PropFail 'secondInstall' $seed $case 'saved time changed' }
                    }
                    Invoke-PropApply $rng $u $case
                }

                # 4. the user changes things after the install
                if ((Test-PropChance $rng 0.35)) { $global:DosProp.Stats.edits++; Invoke-PropUserEdits $rng $u $case }

                # 5. entries planted in the state for things outside the allow-list (an older or tampered state)
                if ((Test-PropChance $rng 0.3)) {
                    $global:DosProp.Stats.planted++
                    $case.Planted = $true
                    $s = Get-Content -LiteralPath $global:DosProp.StateFile -Raw -Encoding UTF8 | ConvertFrom-Json
                    $s.registry = @($s.registry) + @([pscustomobject]@{ path = 'HKLM\SOFTWARE\DosPropOther'; name = 'Run'; exists = $true; kind = 'String'; data = 'planted' },
                        [pscustomobject]@{ path = 'HKLM\SOFTWARE\DosPropOther'; name = 'New'; exists = $true; kind = 'DWord'; data = 1 },
                        [pscustomobject]@{ path = ($u.Keys[0] + '\..\..\DosPropOther'); name = 'Run'; exists = $false; kind = ''; data = $null })
                    $s.services = @($s.services) + @([pscustomobject]@{ name = 'WinDefend'; start = 4; running = $false })
                    $s.tasks = @($s.tasks) + @([pscustomobject]@{ path = '\Microsoft\Windows\Windows Defender\Windows Defender Scheduled Scan'; enabled = $false })
                    $s | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $global:DosProp.StateFile -Encoding UTF8
                }

                $P = Get-PropSnap

                # 6. a damaged / foreign / linked state is refused and nothing is changed
                if ((Test-PropChance $rng 0.2)) {
                    $global:DosProp.Stats.damaged++
                    $good = [IO.File]::ReadAllBytes($global:DosProp.StateFile); $goodHash = Get-PropFileHash $global:DosProp.StateFile
                    $kind = Get-PropPick $rng @('owner', 'truncated', 'nosaved', 'garbage', 'empty', 'link') @(2, 1, 1, 1, 1, 2)
                    $full = [IO.Path]::GetFullPath($global:DosProp.StateFile)
                    $planted = Join-Path $global:DosProp.Sb.Root 'planted-state.json'
                    switch ($kind) {
                        'owner' { $global:DosOwners[$full] = $global:DosProp.StdUser }
                        'truncated' { [IO.File]::WriteAllBytes($global:DosProp.StateFile, $good[0..([int]($good.Length / 2))]) }
                        'nosaved' { $j = [Text.Encoding]::UTF8.GetString($good) -replace '"saved"\s*:\s*"[^"]*"', '"saved": ""'; [IO.File]::WriteAllText($global:DosProp.StateFile, $j) }
                        'garbage' { $b = New-Object byte[] 300; $rng.NextBytes($b); [IO.File]::WriteAllBytes($global:DosProp.StateFile, $b) }
                        'empty' { [IO.File]::WriteAllBytes($global:DosProp.StateFile, (New-Object byte[] 0)) }
                        'link' { [IO.File]::WriteAllBytes($planted, $good); Microsoft.PowerShell.Management\Remove-Item -LiteralPath $global:DosProp.StateFile -Force; New-DosSymlink $global:DosProp.StateFile $planted }
                    }
                    $damagedHash = if ($kind -eq 'link') { '' } else { Get-PropFileHash $global:DosProp.StateFile }
                    $r = Invoke-DosScript $global:DosProp.Undo
                    if ($r.Code -eq 0) { Add-PropFail 'refused' $seed $case "Undo used a $kind state (exit 0)" }
                    foreach ($d in (Compare-PropSnap $P (Get-PropSnap))) { Add-PropFail 'refused' $seed $case "Undo changed the system with a $kind state: $d" }
                    if ($kind -eq 'link') {
                        if (Microsoft.PowerShell.Management\Test-Path -LiteralPath $global:DosProp.StateFile) { Add-PropFail 'refused' $seed $case 'the link state.json was not removed by the data folder protection' }
                        if ((Get-PropFileHash $planted) -ne $goodHash) { Add-PropFail 'refused' $seed $case 'the link target was changed' }
                        Microsoft.PowerShell.Management\Remove-Item -LiteralPath $planted -Force
                        if (Microsoft.PowerShell.Management\Test-Path -LiteralPath $global:DosProp.StateFile) { Microsoft.PowerShell.Management\Remove-Item -LiteralPath $global:DosProp.StateFile -Force }
                    } else {
                        if (-not (Microsoft.PowerShell.Management\Test-Path -LiteralPath $global:DosProp.StateFile)) { Add-PropFail 'refused' $seed $case "the $kind state.json was removed" }
                        elseif ((Get-PropFileHash $global:DosProp.StateFile) -ne $damagedHash) { Add-PropFail 'refused' $seed $case "the $kind state.json was changed" }
                    }
                    # put the good state back for the real Undo below
                    [void]$global:DosOwners.Remove($full)
                    [IO.File]::WriteAllBytes($global:DosProp.StateFile, $good)
                    $case.Notes.Add("refused a $kind state first")
                }

                # 7. undo
                $global:DosProp.Stats.tMid += $tw.ElapsedMilliseconds; $tw.Restart()
                $r = Invoke-DosScript $global:DosProp.Undo
                $global:DosProp.Stats.tUndo += $tw.ElapsedMilliseconds; $tw.Restart()
                $A = Get-PropSnap
                $want = if ($case.Planted) { 1 } else { 0 }
                if ($r.Code -ne $want -or $r.Out -notmatch 'Failed: 0\.') { Add-PropFail 'roundtrip' $seed $case "Undo exit $($r.Code), expected ${want}: $(($r.Out -split "`n" | Where-Object { $_ -cmatch 'FAILED|Skipped' }) -join ' | ')" }
                if ($case.Planted -and -not (Microsoft.PowerShell.Management\Test-Path -LiteralPath $global:DosProp.StateFile)) { Add-PropFail 'roundtrip' $seed $case 'the saved state is gone although Undo skipped saved items' }
                $X = Get-PropExpected $O $P $u $case
                foreach ($d in (Compare-PropSnap $X $A @('V|', 'T|', 'P|'))) {
                    $prop = 'roundtrip'
                    # an entry that is not one of the task files' items and changed although the expectation says "as it was just before Undo": outside
                    $key = $d.Substring(0, $d.IndexOf(': expected'))
                    if ($X[$key] -ceq $P[$key]) {
                        $isItem = $global:DosProp.ItemValueKeys.Contains($key)
                        if (-not $isItem -and $key -notlike 'V|hklm\system\currentcontrolset\services\*|start' -and $key -notlike 'T|*' -and $key -notlike 'P|*') { $prop = 'outside' }
                    }
                    Add-PropFail $prop $seed $case $d
                }
                # keys: Undo deletes no key except the documented ones; a key that was not there before holds no value afterwards
                foreach ($k in @($P.Keys | Where-Object { $_.StartsWith('K|') })) {
                    if (-not $A.ContainsKey($k) -and $X.ContainsKey($k)) { Add-PropFail 'outside' $seed $case "key deleted by Undo: $k" }
                }
                foreach ($k in @($X.Keys | Where-Object { $_.StartsWith('K|') })) {
                    if (-not $A.ContainsKey($k) -and -not $P.ContainsKey($k)) { Add-PropFail 'roundtrip' $seed $case "key not created again: $k" }
                }
                foreach ($k in @(@($U.DeproKeys | Where-Object { -not $O.ContainsKey('K|' + $_.ToLower()) }) + @($(if (-not $case.Planted) { $global:DosProp.OptionsKey })) | Where-Object { $_ })) { if ($A.ContainsKey('K|' + $k.ToLower())) { Add-PropFail 'roundtrip' $seed $case "documented removal not done: $k" } }
                # (Domain OS' own record stays with a kept state)
                $left = @($A.Keys | Where-Object { $_.StartsWith('K|') -and -not $O.ContainsKey($_) -and -not ($case.Planted -and $_ -like 'K|hklm\software\domain os*') })
                $global:DosProp.Stats.leftoverKeys += $left.Count
                $valsOf = @{}
                foreach ($vk in $A.Keys) { if ($vk.StartsWith('V|')) { $kp = $vk.Substring(2, $vk.LastIndexOf('|') - 2); if (-not $valsOf[$kp]) { $valsOf[$kp] = New-Object System.Collections.Generic.List[string] }; $valsOf[$kp].Add($vk) } }
                foreach ($k in $left) {
                    $kp = $k.Substring(2)
                    $vals = @($valsOf[$kp] | Where-Object { $_ })
                    $userMade = @($vals | Where-Object { $P.ContainsKey($_) -and -not $O.ContainsKey($_) -and $_ -like '*|dosprop*' })
                    if ($vals.Count -gt $userMade.Count) { Add-PropFail 'roundtrip' $seed $case "a key that did not exist before still holds values after Undo: $kp ($(@($vals | Where-Object { $userMade -notcontains $_ }) -join ', '))" }
                }

                $global:DosProp.Stats.tCheck += $tw.ElapsedMilliseconds; $tw.Restart()
                # 8. idempotent: Undo again (no state: refused, nothing changes, every case); then, in one case of three (it is
                # a whole Undo again; the run time budget), with the used state put back: nothing changes
                $again = Test-PropChance $rng 0.34
                if ($case.Planted -and $again) {
                    $global:DosProp.Stats.again++
                    $r2 = Invoke-DosScript $global:DosProp.Undo
                    if ($r2.Code -ne 1) { Add-PropFail 'idempotent' $seed $case "Undo again with unknown saved items: exit $($r2.Code)" }
                    foreach ($d in (Compare-PropSnap $A (Get-PropSnap))) { Add-PropFail 'idempotent' $seed $case "Undo again (state kept) changed: $d" }
                }
                if ($r.Code -eq 0) {
                    $r2 = Invoke-DosScript $global:DosProp.Undo
                    if ($r2.Code -eq 0) { Add-PropFail 'idempotent' $seed $case 'a second Undo without a saved state ended with exit 0' }
                    foreach ($d in (Compare-PropSnap $A (Get-PropSnap))) { Add-PropFail 'idempotent' $seed $case "second Undo (no state) changed: $d" }
                    $used = @(Microsoft.PowerShell.Management\Get-ChildItem -LiteralPath $global:DosProp.Sb.Undo -Filter 'state-restored-*.json')
                    if ($used.Count -ne 1) { Add-PropFail 'idempotent' $seed $case "expected one state-restored-*.json, found $($used.Count)" }
                    elseif ($again) {
                        $global:DosProp.Stats.again++
                        Microsoft.PowerShell.Management\Copy-Item -LiteralPath $used[0].FullName -Destination $global:DosProp.StateFile
                        $r3 = Invoke-DosScript $global:DosProp.Undo
                        if ($r3.Code -ne 0) { Add-PropFail 'idempotent' $seed $case "Undo again with the same state: exit $($r3.Code)" }
                        foreach ($d in (Compare-PropSnap $A (Get-PropSnap))) { Add-PropFail 'idempotent' $seed $case "Undo again with the same state changed: $d" }
                    }
                }
                $global:DosProp.Stats.tIdem += $tw.ElapsedMilliseconds
            } catch {
                Add-PropFail 'crash' $seed $case "$($_.Exception.Message) at $($_.InvocationInfo.ScriptLineNumber): $($_.InvocationInfo.Line.Trim())"
            }
        }
    } finally { Remove-DosSandbox $sb }
    $f = @{}; foreach ($p in $global:DosProp.Props) { $f[$p] = [string[]]@($global:DosProp.F[$p]) }
    return [pscustomobject]@{ DosPropResult = $true; F = $f; Stats = $global:DosProp.Stats }
}

function global:Add-PropFail([string]$Prop, [int]$Seed, $Case, [string]$Text) {
    if ($global:DosProp.F[$Prop].Count -ge 40) { return }
    $ctx = ''
    if ($Case) { $ctx = ' [' + ((@($Case.Notes) + @($Case.Edits | ForEach-Object { "user: $_" })) -join '; ') + ']' }
    $global:DosProp.F[$Prop].Add("case seed $Seed (DOS_PROP_SEED=$Seed DOS_PROP_N=1): $Text$ctx")
}
