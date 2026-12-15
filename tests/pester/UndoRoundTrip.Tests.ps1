# Property tests (randomised, seeded) for the saved state and Undo (named Undo* so Pester runs this file last: its cases run
# in background jobs that run.ps1 starts first, while the other test files run): for MANY random starting states the cycle
#   Save-State.ps1 -> the task files' changes (expected.json) -> [second install] -> [user changes] -> Undo-DomainOS.ps1
# must put every item the playbook touches back EXACTLY as it was (value, type, existence), never write anything outside
# the allow-list, be idempotent, keep state.original.json, and refuse a damaged / foreign / linked state.
# The items come from the task files (Get-DomainOSPlaybookItems) and expected.json, not a hand list. The generator and the
# expected result are in UndoRoundTrip.Engine.ps1.
#
#   DOS_PROP_N        number of random states (default 200)
#   DOS_PROP_SEED     first case seed (default: random, printed). Case i uses seed DOS_PROP_SEED + i; every failure names
#                     its case seed, and DOS_PROP_SEED=<that seed> DOS_PROP_N=1 runs exactly that case again.
#   DOS_PROP_REPORT   a file that gets every failure line (Pester's output shortens long lists)
#   DOS_PROP_WORKERS  parallel background jobs (default: processors / 2, 1 - 6; 1 = all cases in this process)
#
# All cases run once (split over the workers, started by run.ps1 before the other test files, or here when this file runs
# alone); each It reports one property. Windows PowerShell 5.1 syntax.
BeforeAll {
    . (Join-Path $PSScriptRoot 'Harness.ps1')
    . (Join-Path $PSScriptRoot 'UndoRoundTrip.Engine.ps1')
    # tests/pester/run.ps1 starts the run before the other test files (the workers run meanwhile); alone, it starts here.
    if ($global:DosPropRun -and -not $global:DosPropRun.Taken) { $run = $global:DosPropRun } else { $run = Start-DosPropRun (Get-DosPropSettings) }
    $run | Add-Member -NotePropertyName Taken -NotePropertyValue $true -Force
    $set = $run.Settings
    $script:N = $set.N
    Write-Host ("Round-trip properties: {0} random states, case seeds {1}..{2}, {3} worker(s). Reproduce a case: DOS_PROP_SEED=<case seed> DOS_PROP_N=1" -f $set.N, $set.Seed, ($set.Seed + $set.N - 1), $set.Workers)
    $res = Receive-DosPropRun $run
    $script:F = $res.F; $script:Stats = $res.Stats; $script:JobErrors = $res.Errors
    # DOS_PROP_REPORT=<file>: every failure line (Pester shortens long lists in its output)
    if ($env:DOS_PROP_REPORT) {
        $lines = @(foreach ($p in $global:DosProp.Props) { foreach ($x in @($script:F[$p])) { "[$p] $x" } }) + @($script:JobErrors | ForEach-Object { "[worker] $_" })
        Set-Content -LiteralPath $env:DOS_PROP_REPORT -Value $lines -Encoding UTF8
    }
    $s = $script:Stats
    Write-Host ("Round-trip properties: {0} cases in {1:n1} s: {2} with user changes after the install, {3} second installs, {4} refused states first, {5} with planted state entries, {6} with an unreadable key, {9} with Undo run again on the same state, {7} with the classic-menu key present without InprocServer32; {8} keys made by the install stayed (empty) after Undo" -f
        $s.cases, $res.Seconds, $s.edits, $s.second, $s.damaged, $s.planted, $s.denied, $s.classicKeyOnly, $s.leftoverKeys, $s.again)
    Write-Host ("  time in ms (all workers): states {0}, save {1}, install+changes {2}, undo {3}, checks {4}, undo again {5}" -f $s.tWorld, $s.tSave, $s.tMid, $s.tUndo, $s.tCheck, $s.tIdem)
    # (DomainOS-Common.ps1 needs %ProgramData% when it is dot-sourced; nothing is written there)
    $pd = $env:ProgramData
    if (-not $pd) { $env:ProgramData = [IO.Path]::GetTempPath() }
    try { $script:U = Initialize-PropUniverse (Join-Path $global:DosPlaybook 'Configuration\Tasks') (Join-Path $global:DosPlaybook 'Executables\expected.json') }
    finally { $env:ProgramData = $pd }
}

Describe 'Save -> apply -> undo, property-based (random seeded starting states)' {
    It 'the item list is complete: every value the task files write is saved for Undo (or a documented special case)' {
        $script:U.Reg.Count | Should -BeGreaterThan 50
        $script:U.Svc.Count | Should -BeGreaterThan 5
        $script:U.Tasks.Count | Should -BeGreaterThan 10
        # the only one: the classic right-click menu's default value (Save-State records whether its key existed)
        @($script:U.Unsaved | Where-Object { $_ -ne "$($global:DosProp.ClassicKey)\InprocServer32|" }) | Should -BeNullOrEmpty
        $undoText = Get-Content -Raw (Join-Path $global:DosPlaybook 'Executables\Undo-DomainOS.ps1')
        foreach ($k in $script:U.DeproKeys) { $undoText.Contains("'" + $k.Split('\')[-1] + "'") | Should -BeTrue -Because "Undo deletes the Deprovisioned mark $k" }
    }
    It 'Undo runs under Windows PowerShell 5.1 (Domain OS Setup, elevation restart), which keeps date-like strings as strings' {
        # ConvertFrom-Json of PowerShell 6+ turns date-like strings ("2026-01-01T00:00:00") into [DateTime]: a saved
        # REG_SZ / MULTI_SZ like that would come back as "01/01/2026 00:00:00" if Undo ran under pwsh (checked by hand
        # with the generator forced to make them). The scripts are started with powershell.exe, which keeps them.
        # Since 2.5.12 Domain OS Setup starts Undo (and Check) with powershell.exe of System32.
        $setup = Get-Content -Raw (Join-Path $global:DosRepo 'setup/src/setup.cpp')
        $setup | Should -Match ([regex]::Escape('std::wstring PowerShell() { return SysDir() + L"\\WindowsPowerShell\\v1.0\\powershell.exe"; }'))
        $setup | Should -Match ([regex]::Escape('RunToFile(PowerShell(), L"-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File \"" + undo'))
        $common = Get-Content -Raw (Join-Path $global:DosPlaybook 'Executables\DomainOS-Common.ps1')
        $common | Should -Match ([regex]::Escape("Start-Process -FilePath (Join-Path `$env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe')"))
    }
    It 'every case ran (no crash in the cycle, every worker answered)' {
        @($script:JobErrors) + @($script:F['crash']) | Where-Object { $_ } | Should -BeNullOrEmpty
        $script:Stats.cases | Should -Be $script:N
    }
    It 'save: changes nothing, records every item (exists / unreadable), state.original.json = state.json' { $script:F['save'] | Should -BeNullOrEmpty }
    It 'save -> apply -> [user changes] -> undo: every touched item is back with its original value, type and existence' { $script:F['roundtrip'] | Should -BeNullOrEmpty }
    It 'undo never writes anything outside the allow-list (planted state entries, neighbour values, other keys)' { $script:F['outside'] | Should -BeNullOrEmpty }
    It 'undo is idempotent: a second run changes nothing (without a state, and with the same state again)' { $script:F['idempotent'] | Should -BeNullOrEmpty }
    It 'a second install keeps state.original.json and the saved original values' { $script:F['secondInstall'] | Should -BeNullOrEmpty }
    It 'a damaged, foreign-owned or linked state is refused and undo changes nothing' { $script:F['refused'] | Should -BeNullOrEmpty }
}

# Found by the property tests above (case seed 9012 and every case with "classic-menu key present without InprocServer32"),
# kept as a fixed minimal case. It failed with the scripts of 2026-12-01 (fixed 2026-12-03, next playbook 2.4.1): Save-State.ps1 records only whether the
# classic-menu key {86ca1aa0-...} existed (classicMenu = true), Undo-DomainOS.ps1 then leaves the key alone, so the
# InprocServer32 sub-key and its empty default value that interface.yml adds stay, and the classic right-click menu stays
# on after Undo. Now classicMenu is the sub-key, classicMenuKey the parent key, and Undo removes only what was added.
Describe 'Minimal reproductions of what the property tests found' {
    BeforeEach {
        Reset-DosWorld
        $script:sb = New-DosSandbox
        Initialize-DosWorldFromTasks $script:sb.Tasks
        Set-DosRegValue 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'CurrentBuild' 'String' '26300'
        Set-DosRegValue 'HKLM\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled' 'DWord' 1
        $r = Invoke-DosScript (Join-Path $script:sb.Exe 'Install-DomainOS.ps1') @{ Part = 'Tools' }
        if ($r.Code -ne 0) { throw "Install -Part Tools failed: $($r.Out)" }
        Enable-DosSystemRunner
    }
    AfterEach { Remove-DosSandbox $script:sb }

    It 'classic-menu key there but empty before the install: after Undo the classic right-click menu is off again (no InprocServer32 default value)' {
        $ck = $global:DosProp.ClassicKey
        $item = @((Get-Content -LiteralPath (Join-Path $script:sb.Exe 'expected.json') -Raw -Encoding UTF8 | ConvertFrom-Json).items |
            Where-Object { $_.kind -eq 'registryValue' -and $_.path -eq "$ck\InprocServer32" -and $_.value -eq '' })
        $item.Count | Should -Be 1 -Because 'interface.yml sets the empty default value of InprocServer32 (the classic menu switch)'
        New-DosRegKey $ck                                                          # the key is there, nothing in it
        $r = Invoke-DosScript (Join-Path $script:sb.Exe 'Save-State.ps1')
        $r.Code | Should -Be 0 -Because $r.Out
        Set-DosRegValue "$ck\InprocServer32" '' 'String' ([string]$item[0].data)    # what the install does
        $r = Invoke-DosScript (Join-Path $script:sb.Exe 'Undo-DomainOS.ps1')
        $r.Code | Should -Be 0 -Because $r.Out
        Test-DosRegKey $ck | Should -BeTrue -Because 'the key was there before'
        (Get-DosRegValues "$ck\InprocServer32").Contains('') | Should -BeFalse -Because 'the empty default value of InprocServer32 switches the classic menu on; it was not there before the install'
    }
}
