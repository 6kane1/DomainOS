# The scripts that change one thing each and have to put it back: device power saving, Windows Update defaults, the power
# plan, the link tracking service, removed components, the hung-programs menu entry.
BeforeAll {
    . (Join-Path $PSScriptRoot 'Harness.ps1')
    function script:Edit-Script([string]$Name, [hashtable]$Replace) {
        $p = Join-Path $script:sb.Exe $Name; $t = [IO.File]::ReadAllText($p)
        foreach ($k in $Replace.Keys) { $t.Contains($k) | Should -BeTrue -Because "$Name no longer contains: $k"; $t = $t.Replace($k, $Replace[$k]) }
        [IO.File]::WriteAllText($p, $t, (New-Object Text.UTF8Encoding($true)))
        return $p
    }
}

Describe 'Set-DevicePower.ps1' {
    BeforeEach {
        Reset-DosWorld; $script:sb = New-DosSandbox
        $global:DosPower = [ordered]@{ 'PCI\NET_0' = $true; 'USB\HUB_0' = $true; 'USB\OLD_0' = $false }
        function global:Get-CimInstance { [CmdletBinding()] param([string]$Namespace, [string]$ClassName) foreach ($n in $global:DosPower.Keys) { [pscustomobject]@{ InstanceName = $n; Enable = $global:DosPower[$n] } } }
        function global:Set-CimInstance { [CmdletBinding()] param($InputObject, $Property) if ($global:DosPowerStuck -contains $InputObject.InstanceName) { throw 'refused' }; $global:DosPower[$InputObject.InstanceName] = [bool]$Property.Enable }
        $global:DosPowerStuck = @()
        $script:dp = Join-Path $script:sb.Exe 'Set-DevicePower.ps1'; $script:list = Join-Path $script:sb.Undo 'devicepower.json'
    }
    AfterEach { Remove-DosSandbox $script:sb; Remove-Item -LiteralPath Function:\Get-CimInstance, Function:\Set-CimInstance -ErrorAction SilentlyContinue }

    It 'a device added between two installs is put back by Undo too; one that never had power saving on is not switched on' {
        (Invoke-DosScript $script:dp).Code | Should -Be 0
        $global:DosPower['USB\NEW_0'] = $true
        (Invoke-DosScript $script:dp).Code | Should -Be 0
        @($global:DosPower.Values | Where-Object { $_ }).Count | Should -Be 0
        @((Get-Content -Raw $script:list | ConvertFrom-Json).devices) | Should -Be @('PCI\NET_0', 'USB\HUB_0', 'USB\NEW_0')
        (Invoke-DosScript $script:dp).Code | Should -Be 0 -Because 'a third install with nothing new keeps the list'
        @((Get-Content -Raw $script:list | ConvertFrom-Json).devices).Count | Should -Be 3
        $r = Invoke-DosScript $script:dp @{ Restore = $true }
        $r.Code | Should -Be 0 -Because $r.Out
        foreach ($n in 'PCI\NET_0', 'USB\HUB_0', 'USB\NEW_0') { $global:DosPower[$n] | Should -BeTrue -Because $n }
        $global:DosPower['USB\OLD_0'] | Should -BeFalse
        Test-Path -LiteralPath $script:list | Should -BeFalse
    }
    It 'a device that refuses on Undo: exit 1, the list is kept' {
        (Invoke-DosScript $script:dp).Code | Should -Be 0
        $global:DosPowerStuck = @('USB\HUB_0')
        (Invoke-DosScript $script:dp @{ Restore = $true }).Code | Should -Be 1
        Test-Path -LiteralPath $script:list | Should -BeTrue
    }
    It 'a list a standard account planted is not used and nothing is switched' {
        New-Item -ItemType Directory -Force -Path $script:sb.Undo | Out-Null
        Set-Content -LiteralPath $script:list -Value '{"devices":["X"]}'
        $global:DosOwners[[IO.Path]::GetFullPath($script:list)] = 'S-1-5-21-1-2-3-1002'
        (Invoke-DosScript $script:dp).Out | Should -Match 'FAILED'
        $global:DosPower['PCI\NET_0'] | Should -BeTrue
    }
}

Describe 'Restore-Updates.ps1 ("Give Windows Update back its defaults")' {
    BeforeEach {
        Reset-DosWorld; $script:sb = New-DosSandbox
        $script:wu = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; $script:opt = 'HKLM\SOFTWARE\Domain OS\Options'
        foreach ($n in 'TargetReleaseVersion', 'ProductVersion', 'TargetReleaseVersionInfo', 'ExcludeWUDriversInQualityUpdate') { Set-DosRegValue $script:wu $n 'DWord' 1 }
        Set-DosRegValue 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching' 'SearchOrderConfig' 'DWord' 0
        foreach ($n in 'updates-no-feature', 'updates-no-drivers', 'ui-dark') { Set-DosRegValue $script:opt $n 'DWord' 1 }
    }
    AfterEach { Remove-DosSandbox $script:sb }
    It 'takes the values away and the two options out of the record, so Check no longer expects them' {
        $r = Invoke-DosScript (Join-Path $script:sb.Exe 'Restore-Updates.ps1')
        $r.Code | Should -Be 0 -Because $r.Out
        (Get-DosRegValues $script:wu).Count | Should -Be 0
        Get-DosRegValue 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching' 'SearchOrderConfig' | Should -Be 1
        @((Get-DosRegValues $script:opt).Keys) | Should -Be @('ui-dark')
        $r.Out | Should -Match 'Still set by Domain OS.*preview builds'
    }
    It 'says so and ends with 1 when a value cannot be removed' {
        $keep = ${function:global:Remove-ItemProperty}
        try {
            ${function:global:Remove-ItemProperty} = { [CmdletBinding()] param([string[]]$LiteralPath, [string[]]$Name, [switch]$Force) Write-Error 'Access is denied' }
            $r = Invoke-DosScript (Join-Path $script:sb.Exe 'Restore-Updates.ps1')
        } finally { ${function:global:Remove-ItemProperty} = $keep }
        $r.Code | Should -Be 1
        $r.Out | Should -Match 'FAILED: not everything .*TargetReleaseVersion'
    }
}

Describe 'Set-PowerPlan.ps1 -Restore' {
    BeforeEach {
        Reset-DosWorld; $script:sb = New-DosSandbox
        $script:ours = 'beff29ce-3f07-4f91-88d1-8ca5023c6112'; $script:bal = '381b4222-f694-41f0-9685-ff5bb260df2e'; $script:mine = '11111111-2222-3333-4444-555555555555'
        $global:DosPlans = @($script:ours, $script:bal, $script:mine); $global:DosActive = $script:ours; $global:DosPlanStuck = $false
        function global:powercfg.exe {
            $global:LASTEXITCODE = 0
            switch ($args[0]) {
                '/getactivescheme' { "Power Scheme GUID: $($global:DosActive)  (x)" }
                '/list' { $global:DosPlans | ForEach-Object { "Power Scheme GUID: $_  (x)" } }
                '/setactive' { if (-not $global:DosPlanStuck) { $global:DosActive = $args[1] } }
                '/delete' { $id = $args[1]; if ($global:DosActive -ne $id) { $global:DosPlans = @($global:DosPlans | Where-Object { $_ -ne $id }) } }
            }
        }
        New-Item -ItemType Directory -Force -Path $script:sb.Undo | Out-Null
        $script:prev = Join-Path $script:sb.Undo 'power-plan-before.txt'
        $script:pp = Join-Path $script:sb.Exe 'Set-PowerPlan.ps1'
    }
    AfterEach { Remove-DosSandbox $script:sb; Remove-Item -LiteralPath Function:\powercfg.exe -ErrorAction SilentlyContinue }
    It 'the saved plan is active again and the Domain OS plan is gone' {
        Set-Content -LiteralPath $script:prev -Value $script:mine
        (Invoke-DosScript $script:pp @{ Restore = $true }).Code | Should -Be 0
        $global:DosActive | Should -Be $script:mine
        $global:DosPlans | Should -Not -Contain $script:ours
        Test-Path -LiteralPath $script:prev | Should -BeFalse
    }
    It 'the saved plan was deleted since: Balanced' {
        Set-Content -LiteralPath $script:prev -Value '99999999-2222-3333-4444-555555555555'
        (Invoke-DosScript $script:pp @{ Restore = $true }).Code | Should -Be 0
        $global:DosActive | Should -Be $script:bal
    }
    It 'an update without the option (-KeepOther): a plan the user chose since stays active' {
        Set-Content -LiteralPath $script:prev -Value $script:bal
        $global:DosActive = $script:mine
        (Invoke-DosScript $script:pp @{ Restore = $true; KeepOther = $true }).Code | Should -Be 0
        $global:DosActive | Should -Be $script:mine
        $global:DosPlans | Should -Not -Contain $script:ours
    }
    It 'Windows does not switch: exit 1, the saved plan is kept' {
        Set-Content -LiteralPath $script:prev -Value $script:mine
        $global:DosPlanStuck = $true
        (Invoke-DosScript $script:pp @{ Restore = $true }).Code | Should -Be 1
        Test-Path -LiteralPath $script:prev | Should -BeTrue
        $global:DosPlans | Should -Contain $script:ours
    }
}

Describe 'Set-TrkWks.ps1' {
    BeforeEach { Reset-DosWorld; $script:sb = New-DosSandbox; $script:key = 'HKLM\SYSTEM\CurrentControlSet\Services\TrkWks' }
    AfterEach { Remove-DosSandbox $script:sb }
    It 'a service that is there is not touched, whatever its start type' {
        Set-DosRegValue $script:key 'Start' 'DWord' 3
        $r = Invoke-DosScript (Join-Path $script:sb.Exe 'Set-TrkWks.ps1')
        $r.Code | Should -Be 0 -Because $r.Out
        Get-DosRegValue $script:key 'Start' | Should -Be 3
        $global:DosCalls | Where-Object { $_ -like '*TrkWks*' } | Should -BeNullOrEmpty
    }
    It 'not there and nothing saved: nothing to do' { (Invoke-DosScript (Join-Path $script:sb.Exe 'Set-TrkWks.ps1')).Code | Should -Be 0 }
    It 'deleted by 1.6.7-2.1.0: a copy of another account is refused (exit 1)' {
        New-Item -ItemType Directory -Force -Path $script:sb.Undo | Out-Null
        $b = Join-Path $script:sb.Undo 'TrkWks.reg'; Set-Content -LiteralPath $b -Value 'x'
        $global:DosOwners[[IO.Path]::GetFullPath($b)] = 'S-1-5-21-1-2-3-1002'
        $r = Invoke-DosScript (Join-Path $script:sb.Exe 'Set-TrkWks.ps1')
        $r.Code | Should -Be 1
        $r.Out | Should -Match 'FAILED: the saved registration'
    }
}

Describe 'Set-Capabilities.ps1 -Restore' {
    BeforeEach {
        Reset-DosWorld; $script:sb = New-DosSandbox
        New-Item -ItemType Directory -Force -Path $script:sb.Undo | Out-Null
        $script:list = Join-Path $script:sb.Undo 'capabilities.json'
        Set-Content -LiteralPath $script:list -Value '{"removed":["Hello.Face.20134~~~~0.0.1.0","Print.Fax.Scan~~~~0.0.1.0","Evil.Thing~~~~1"]}'
        $global:DosCaps = @{}; $global:DosCapFail = $false
        function global:Get-WindowsCapability { [CmdletBinding()] param([switch]$Online, [string]$Name) [pscustomobject]@{ Name = $Name; State = $(if ($global:DosCaps[$Name]) { 'Installed' } else { 'NotPresent' }) } }
        function global:Add-WindowsCapability { [CmdletBinding()] param([switch]$Online, [string]$Name) if ($global:DosCapFail) { throw 'no Windows Update' }; $global:DosCaps[$Name] = $true }
        $script:cap = Join-Path $script:sb.Exe 'Set-Capabilities.ps1'
    }
    AfterEach { Remove-DosSandbox $script:sb; Remove-Item -LiteralPath Function:\Get-WindowsCapability, Function:\Add-WindowsCapability -ErrorAction SilentlyContinue }
    It 'one option unticked: only its component comes back, the other stays on the list' {
        (Invoke-DosScript $script:cap @{ Restore = $true; Group = 'Face' }).Code | Should -Be 0
        @($global:DosCaps.Keys) | Should -Be @('Hello.Face.20134~~~~0.0.1.0')
        @((Get-Content -Raw $script:list | ConvertFrom-Json).removed) | Should -Be @('Print.Fax.Scan~~~~0.0.1.0')
    }
    It 'Undo: both come back, a name of neither group is never installed, the list goes' {
        (Invoke-DosScript $script:cap @{ Restore = $true }).Code | Should -Be 0
        @($global:DosCaps.Keys | Sort-Object) | Should -Be @('Hello.Face.20134~~~~0.0.1.0', 'Print.Fax.Scan~~~~0.0.1.0')
        Test-Path -LiteralPath $script:list | Should -BeFalse
    }
    It 'without Windows Update: exit 2 and the names stay for the next try' {
        $global:DosCapFail = $true
        $r = Invoke-DosScript $script:cap @{ Restore = $true }
        $r.Code | Should -Be 2
        $r.Out | Should -Match 'Optional features'
        @((Get-Content -Raw $script:list | ConvertFrom-Json).removed).Count | Should -Be 2
    }
}

Describe 'Taskbar pins put back (Restore-DomainOSTaskbarPins)' {
    BeforeEach {
        Reset-DosWorld; $script:sb = New-DosSandbox
        . (Join-Path $script:sb.Exe 'DomainOS-Common.ps1')
        $script:saved = Join-Path $script:sb.Undo 'Taskbar/tester'; $script:pins = Join-Path $env:APPDATA 'Microsoft/Internet Explorer/Quick Launch/User Pinned/TaskBar'
        New-Item -ItemType Directory -Force -Path (Join-Path $script:saved 'pins'), $script:pins | Out-Null
        Set-Content -LiteralPath (Join-Path $script:saved 'saved.txt') -Value x
        Set-Content -LiteralPath (Join-Path $script:saved 'pins/Old.lnk') -Value x
    }
    AfterEach { Remove-DosSandbox $script:sb }
    It 'an update without "clean taskbar": an empty taskbar gets the old pins back' {
        Set-DosRegValue 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Taskband' 'Favorites' 'Binary' ([byte[]]@(255))
        $r = Restore-DomainOSTaskbarPins -OnlyWhenEmpty
        $r.error | Should -Be ''
        Test-Path -LiteralPath (Join-Path $script:pins 'Old.lnk') | Should -BeTrue
        Test-Path -LiteralPath $script:saved | Should -BeFalse
    }
    It 'pins made since stay, and the saved ones are kept for Undo' {
        Set-Content -LiteralPath (Join-Path $script:pins 'New.lnk') -Value x
        (Restore-DomainOSTaskbarPins -OnlyWhenEmpty).text | Should -Match 'they stay'
        Test-Path -LiteralPath (Join-Path $script:pins 'Old.lnk') | Should -BeFalse
        Test-Path -LiteralPath $script:saved | Should -BeTrue
    }
}

Describe 'DomainOS-Menu.ps1: close programs that do not respond' {
    It 'the list is read from CSV, so it works on a Russian Windows' {
        $t = [IO.File]::ReadAllText((Join-Path $global:DosPlaybook 'Executables/DomainOS-Menu.ps1'))
        $t | Should -Match "/fo csv /nh"
        $t | Should -Not -Match "Matches\(\`$out, 'PID'\)"
        $rx = [regex]::Match($t, "-match '(\^[^']+)' \}").Groups[1].Value
        '"game.exe","1234","Console","1","1 234 K"' | Should -Match $rx
        'Информация: отсутствуют задачи, отвечающие заданным критериям.' | Should -Not -Match $rx
    }
}

Describe 'Set-Wallpapers.ps1: Windows Spotlight on the desktop and the light pictures of 2.5.8' {
    It 'background type 3 is saved and put back through its own key, and the light set goes on install and Undo' {
        $t = [IO.File]::ReadAllText((Join-Path $global:DosPlaybook 'Executables/Set-Wallpapers.ps1'))
        $i = $t.IndexOf('if ($Restore) {'); $j = $t.IndexOf('# ======================================== Install')
        $restore = $t.Substring($i, $j - $i); $install = $t.Substring($j)
        $install | Should -Match "reg\.exe export \`$spotKey \(Join-Path \`$undo 'DesktopSpotlight\.reg'\)"
        $restore | Should -Match "backgroundType -eq 3"
        $restore | Should -Match "'BackgroundType' -Value 3"
        $restore | Should -Match 'Remove-LightLook'
        $install | Should -Match 'Remove-LightLook'
        $restore.IndexOf('if ($KeepOther)') | Should -BeLessThan $restore.IndexOf('SetWallpaper($picture)')
    }
}
