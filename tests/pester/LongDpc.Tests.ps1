# 2.5.10: the long DPC thresholds Domain OS 2.5.4-2.5.5 set (LongDpcRuntimeThreshold 50 / LongDpcQueueThreshold 2)
# are removed on install even when an earlier install recorded them as the ORIGINAL state (owner's PC 2026-12-11:
# Undo of 2.5.8, values still 50 / 2, then 2.5.6 installed; Save-State kept 50 / 2 as original, Restore-Defaults
# "restored" 50 / 2 and Check warned). Save-State.ps1 then Restore-Defaults.ps1, as main.yml runs them.
BeforeAll { . (Join-Path $PSScriptRoot 'Harness.ps1') }

Describe 'Long DPC leftovers (Save-State.ps1 + Restore-Defaults.ps1)' {
    BeforeEach {
        Reset-DosWorld
        $script:sb = New-DosSandbox
        Initialize-DosWorldFromTasks $script:sb.Tasks
        Set-DosRegValue 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'CurrentBuild' 'String' '26300'
        $script:ss = Join-Path $script:sb.Exe 'Save-State.ps1'
        $script:rd = Join-Path $script:sb.Exe 'Restore-Defaults.ps1'
        $script:state = Join-Path $script:sb.Undo 'state.json'
        $script:orig = Join-Path $script:sb.Undo 'state.original.json'
        $script:kern = 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Kernel'
        New-Item -ItemType Directory -Force -Path $script:sb.Undo | Out-Null
        function script:New-State($run, $queue) {
            $reg = @()
            foreach ($p in @(@('LongDpcRuntimeThreshold', $run), @('LongDpcQueueThreshold', $queue))) {
                if ($null -eq $p[1]) { $reg += [ordered]@{ path = $script:kern; name = $p[0]; exists = $false; kind = ''; data = $null } }
                else { $reg += [ordered]@{ path = $script:kern; name = $p[0]; exists = $true; kind = 'DWord'; data = $p[1] } }
            }
            return [ordered]@{ saved = 'saved-after-undo'; user = 'PC\tester'; build = '26300'; hibernate = $false; oneDrive = $false; apps = @()
                versions = @('2.5.6'); registry = $reg; services = @(); tasks = @() }
        }
        function script:Get-Saved([string]$f, [string]$n) { (Get-Content -Raw $f | ConvertFrom-Json).registry | Where-Object { $_.path -eq $script:kern -and $_.name -eq $n } }
    }
    AfterEach { Remove-DosSandbox $script:sb }

    It "owner's case: saved state 50 / 2, values 50 / 2 -> both deleted, state.json and state.original.json rewritten to absent, .bak kept" {
        $s = New-State 50 2
        $s | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $script:state -Encoding UTF8
        $s | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $script:orig -Encoding UTF8
        $origBefore = Get-Content -Raw $script:orig
        Set-DosRegValue $script:kern 'LongDpcRuntimeThreshold' 'DWord' 50
        Set-DosRegValue $script:kern 'LongDpcQueueThreshold' 'DWord' 2

        $r = Invoke-DosScript $script:ss
        $r.Code | Should -Be 0 -Because $r.Out
        $r.Out | Should -Match 'state\.json recorded .*LongDpcRuntimeThreshold = 50 as the original.*now recorded as did not exist'
        $r.Out | Should -Match 'state\.original\.json recorded .*LongDpcQueueThreshold = 2 as the original'
        foreach ($f in $script:state, $script:orig) {
            foreach ($n in 'LongDpcRuntimeThreshold', 'LongDpcQueueThreshold') { (Get-Saved $f $n).exists | Should -BeFalse -Because "$f must not keep 50 / 2 as the original (Undo would put it back)" }
            Test-Path -LiteralPath "$f.bak" | Should -BeTrue
            (Get-Saved "$f.bak" 'LongDpcRuntimeThreshold').data | Should -Be 50 -Because 'the .bak is the file as it was'
            Test-Path -LiteralPath "$f.tmp" | Should -BeFalse
        }
        (Get-Content -Raw "$script:orig.bak") | Should -Be $origBefore
        (Get-Content -Raw $script:state | ConvertFrom-Json).saved | Should -Be 'saved-after-undo' -Because 'the rest of the original state is kept'

        $d = Invoke-DosScript $script:rd
        $d.Code | Should -Be 0 -Because $d.Out
        $k = Get-DosRegValues $script:kern
        $k.Contains('LongDpcRuntimeThreshold') | Should -BeFalse
        $k.Contains('LongDpcQueueThreshold') | Should -BeFalse
        $d.Out | Should -Match 'LongDpcRuntimeThreshold = 50 removed'
        $d.Out | Should -Match 'LongDpcQueueThreshold = 2 removed'

        # a second install: nothing left to fix, the .bak is not replaced by a corrected copy
        $r2 = Invoke-DosScript $script:ss
        $r2.Code | Should -Be 0
        $r2.Out | Should -Not -Match 'as the original'
        (Get-Content -Raw "$script:orig.bak") | Should -Be $origBefore
    }

    It 'a state saved by 2.5.6 with 50 / 2 is treated as absent by Restore-Defaults even when Save-State did not correct it' {
        (New-State 50 2) | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $script:state -Encoding UTF8
        Set-DosRegValue $script:kern 'LongDpcRuntimeThreshold' 'DWord' 50
        Set-DosRegValue $script:kern 'LongDpcQueueThreshold' 'DWord' 2
        $d = Invoke-DosScript $script:rd
        $d.Code | Should -Be 0 -Because $d.Out
        (Get-DosRegValues $script:kern).Contains('LongDpcRuntimeThreshold') | Should -BeFalse
        (Get-DosRegValues $script:kern).Contains('LongDpcQueueThreshold') | Should -BeFalse
        $d.Out | Should -Match "held Domain OS's own value"
    }

    It 'values 50 / 2 not in the saved state at all: deleted' {
        $s = New-State 50 2; $s.registry = @()
        $s | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $script:state -Encoding UTF8
        Set-DosRegValue $script:kern 'LongDpcRuntimeThreshold' 'DWord' 50
        Set-DosRegValue $script:kern 'LongDpcQueueThreshold' 'DWord' 2
        (Invoke-DosScript $script:ss).Code | Should -Be 0
        $d = Invoke-DosScript $script:rd
        $d.Code | Should -Be 0 -Because $d.Out
        (Get-DosRegValues $script:kern).Contains('LongDpcRuntimeThreshold') | Should -BeFalse
        (Get-DosRegValues $script:kern).Contains('LongDpcQueueThreshold') | Should -BeFalse
    }

    It 'saved state holds a user value (77): it is written back, the state keeps 77' {
        (New-State 77 77) | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $script:state -Encoding UTF8
        Set-DosRegValue $script:kern 'LongDpcRuntimeThreshold' 'DWord' 50
        Set-DosRegValue $script:kern 'LongDpcQueueThreshold' 'DWord' 2
        $r = Invoke-DosScript $script:ss
        $r.Code | Should -Be 0 -Because $r.Out
        (Get-Saved $script:state 'LongDpcRuntimeThreshold').data | Should -Be 77
        Test-Path -LiteralPath "$script:state.bak" | Should -BeFalse -Because 'nothing to correct'
        $d = Invoke-DosScript $script:rd
        $d.Code | Should -Be 0 -Because $d.Out
        Get-DosRegValue $script:kern 'LongDpcRuntimeThreshold' | Should -Be 77
        Get-DosRegValue $script:kern 'LongDpcQueueThreshold' | Should -Be 77
    }

    It 'current value is a user value (77): left untouched' {
        (New-State $null $null) | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $script:state -Encoding UTF8
        Set-DosRegValue $script:kern 'LongDpcRuntimeThreshold' 'DWord' 77
        Set-DosRegValue $script:kern 'LongDpcQueueThreshold' 'DWord' 77
        (Invoke-DosScript $script:ss).Code | Should -Be 0
        $d = Invoke-DosScript $script:rd
        $d.Code | Should -Be 0 -Because $d.Out
        Get-DosRegValue $script:kern 'LongDpcRuntimeThreshold' | Should -Be 77
        Get-DosRegValue $script:kern 'LongDpcQueueThreshold' | Should -Be 77
        $d.Out | Should -Match 'is not the value Domain OS set .*left alone'
    }

    It 'a failure while removing never stops the install (exit 0)' {
        (New-State 50 2) | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $script:state -Encoding UTF8
        Set-DosRegValue $script:kern 'LongDpcRuntimeThreshold' 'DWord' 50
        $keep = ${function:global:Remove-ItemProperty}
        try {
            ${function:global:Remove-ItemProperty} = { [CmdletBinding()] param([string[]]$LiteralPath, [string[]]$Name, [switch]$Force) throw 'Access is denied' }
            $d = Invoke-DosScript $script:rd
        } finally { ${function:global:Remove-ItemProperty} = $keep }
        $d.Code | Should -Be 0 -Because $d.Out
        $d.Out | Should -Match 'Could not remove .*LongDpcRuntimeThreshold \(the install goes on\)'
    }
}
