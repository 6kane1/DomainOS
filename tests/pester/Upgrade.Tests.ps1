# Updates (2.5.11): Save-State.ps1, the new option record (as Tasks\options.yml writes it) and both runs of
# Restore-Defaults.ps1 over a PC an earlier version was applied to; and Undo after an update from any published version.
BeforeAll {
    . (Join-Path $PSScriptRoot 'Harness.ps1')
    # A saved entry: what was there before Domain OS ($null = the value did not exist).
    function script:Reg([string]$Path, [string]$Name, $Data, [string]$Kind = 'DWord') {
        if ($null -eq $Data) { return [ordered]@{ path = $Path; name = $Name; exists = $false; kind = ''; data = $null } }
        return [ordered]@{ path = $Path; name = $Name; exists = $true; kind = $Kind; data = $Data }
    }
    # The data of a list entry as the registry holds it.
    function script:ConvertFrom-Text([string]$Kind, [string]$Text) {
        switch ($Kind) {
            'DWord' { return [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$Text), 0) }
            'Binary' { return , ([byte[]](0..($Text.Length / 2 - 1) | ForEach-Object { [Convert]::ToByte($Text.Substring($_ * 2, 2), 16) })) }
            default { return $Text }
        }
    }
    function script:Set-Options([string[]]$On) {
        if (Test-DosRegKey 'HKLM\SOFTWARE\Domain OS\Options') { Remove-Item -LiteralPath 'HKLM:\SOFTWARE\Domain OS\Options' -Recurse }
        New-DosRegKey 'HKLM\SOFTWARE\Domain OS\Options'
        foreach ($o in $On) { Set-DosRegValue 'HKLM\SOFTWARE\Domain OS\Options' $o 'DWord' 1 }
    }
    function script:Save-TestState([string[]]$Versions, $Registry = @(), $Services = @(), $Tasks = @(), [hashtable]$More = @{}) {
        New-Item -ItemType Directory -Force -Path $script:sb.Undo | Out-Null
        $s = [ordered]@{ saved = 'first'; user = 'PC\tester'; build = '26300'; hibernate = $false; oneDrive = $false; apps = @(); versions = $Versions; registry = @($Registry); services = @($Services); tasks = @($Tasks); classicMenu = $true }
        foreach ($k in $More.Keys) { $s[$k] = $More[$k] }
        $s | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $script:sb.Undo 'state.json') -Encoding UTF8
    }
    # One install: state, the new options, the two runs. Returns the output of the runs.
    function script:Update-DomainOS([string[]]$Options, [switch]$StopAfterOptions) {
        $a = Invoke-DosScript (Join-Path $script:sb.Exe 'Save-State.ps1')
        $a.Code | Should -Be 0 -Because $a.Out
        Set-Options $Options
        if ($StopAfterOptions) { return '' }
        $b = Invoke-DosScript $script:rd
        $b.Code | Should -Be 0 -Because $b.Out
        $c = Invoke-DosScript $script:rd @{ User = $true }
        $c.Code | Should -Be 0 -Because $c.Out
        return ($b.Out + "`n" + $c.Out)
    }
    function script:Has([string]$Path, [string]$Name) { return (Get-DosRegValues $Path).Contains($Name) }
    function script:Svc([string]$Name) { return (Get-DosRegValue "HKLM\SYSTEM\CurrentControlSet\Services\$Name" 'Start') }
    function script:Set-Svc([string]$Name, [int]$Start) { Set-DosRegValue "HKLM\SYSTEM\CurrentControlSet\Services\$Name" 'Start' 'DWord' $Start }
    $script:wu = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
    $script:defaults = @('install-scheduler', 'install-runtimes', 'wallpaper', 'updates-no-feature', 'updates-no-drivers', 'taskbar-clean', 'ui-dark', 'apps-basic', 'apps-onedrive', 'svc-basic', 'power-plan')
}

Describe 'Update over an earlier version (Save-State + options + Restore-Defaults)' {
    BeforeEach {
        Reset-DosWorld
        $script:sb = New-DosSandbox
        Set-DosRegValue 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'CurrentBuild' 'String' '26300'
        # the scripts Restore-Defaults starts (Set-PowerPlan, Set-Wallpapers ...) are recorded, not run
        $script:rd = Join-Path $script:sb.Exe 'Restore-Defaults.ps1'
        $text = [IO.File]::ReadAllText($script:rd)
        $text.Contains('    & $ps -NoProfile') | Should -BeTrue
        [IO.File]::WriteAllText($script:rd, $text.Replace('    & $ps -NoProfile', '    Invoke-DosTool -NoProfile'), (New-Object Text.UTF8Encoding($true)))
        $global:DosTools = New-Object System.Collections.Generic.List[string]
        $global:DosToolCode = 0
        function global:Invoke-DosTool { $global:DosTools.Add(($args | ForEach-Object { $_ } | Select-Object -Skip 5) -join ' '); $global:LASTEXITCODE = $global:DosToolCode }
        function global:powercfg.exe { $global:DosTools.Add("powercfg $args"); $global:LASTEXITCODE = 0 }
        . { . (Join-Path $global:DosPlaybook 'Executables\DomainOS-Common.ps1'); $script:dropped = $DomainOSDroppedRegistry; $script:kept = $DomainOSKeptApps; $script:mark = $DomainOSDeprovisionedKey }
    }
    AfterEach { Remove-DosSandbox $script:sb; Remove-Item -LiteralPath Function:\Invoke-DosTool, Function:\powercfg.exe -ErrorAction SilentlyContinue }

    It 'every value an earlier version set and this one does not goes back, HKLM and HKCU' {
        $reg = @()
        foreach ($v in $script:dropped) {
            $reg += Reg $v[0] $v[1] $null
            Set-DosRegValue $v[0] $v[1] $v[2] (ConvertFrom-Text $v[2] $v[$v.Count - 1])     # the last data in the list: 2.5.8 light
        }
        Save-TestState @('2.2.4', '2.5.8') $reg
        $out = Update-DomainOS $script:defaults
        $left = @($script:dropped | Where-Object { Has $_[0] $_[1] } | ForEach-Object { "$($_[0])\$($_[1])" })
        $left | Should -BeNullOrEmpty -Because $out
    }

    It 'a value the user changed since stays, and one that was like that before Domain OS is left alone' {
        $k = 'HKCU\Software\Microsoft\Windows\DWM'
        Save-TestState @('2.5.8') @((Reg $k 'AccentColor' 123), (Reg 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 1))
        Set-DosRegValue $k 'AccentColor' 'DWord' 777
        Set-DosRegValue 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 'DWord' 1
        $null = Update-DomainOS $script:defaults
        Get-DosRegValue $k 'AccentColor' | Should -Be 777
        Get-DosRegValue 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' | Should -Be 1
    }

    It 'the options of 2.5.7 not ticked now: their services come back; a ticked one stays off' {
        $svc = @(foreach ($n in 'LanmanServer', 'Spooler', 'PrintNotify', 'WbioSrvc', 'lfsvc') { Set-Svc $n 4; [ordered]@{ name = $n; start = 3; running = $true } })
        Save-TestState @('2.5.7') @() $svc
        Set-Options @('svc-no-printer', 'svc-no-sharing', 'svc-no-sensors')
        $null = Update-DomainOS ($script:defaults + 'svc-no-printer')
        Svc 'LanmanServer' | Should -Be 3
        Svc 'WbioSrvc' | Should -Be 3
        Svc 'lfsvc' | Should -Be 3
        Svc 'Spooler' | Should -Be 4 -Because 'the option is still ticked'
        Svc 'PrintNotify' | Should -Be 4
    }

    It 'the capture service leaves svc-no-sensors (2.5.18): given back where the option had switched it off, not where the user had' {
        foreach ($c in @(@('svc-no-sensors'), 3), @(@('svc-basic'), 4)) {
            Set-Svc 'BcastDVRUserService' 4
            Save-TestState @('2.5.17') @() @([ordered]@{ name = 'BcastDVRUserService'; start = 3; running = $false })
            Remove-Item -LiteralPath (Join-Path $script:sb.Undo 'upgrade.json') -ErrorAction SilentlyContinue
            Set-Options $c[0]
            $null = Update-DomainOS ($script:defaults + $c[0])
            Svc 'BcastDVRUserService' | Should -Be $c[1]
        }
    }

    It 'search, the 26H2 pin, drivers, notifications, hibernation, power plan and background apps: unticking puts each back' {
        $push = 'HKCU\Software\Microsoft\Windows\CurrentVersion\PushNotifications'; $apps = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy'
        Save-TestState @('2.5.0') @((Reg $script:wu 'TargetReleaseVersion' $null), (Reg $script:wu 'ProductVersion' $null), (Reg $script:wu 'TargetReleaseVersionInfo' $null),
            (Reg 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching' 'SearchOrderConfig' 1), (Reg $push 'ToastEnabled' 1), (Reg $apps 'LetAppsRunInBackground' $null)) @([ordered]@{ name = 'WSearch'; start = 2; running = $true }) @(
            [ordered]@{ path = '\Microsoft\Windows\Maps\MapsUpdateTask'; enabled = $true }) @{ hibernate = $true }
        Set-DosRegValue $script:wu 'TargetReleaseVersion' 'DWord' 1; Set-DosRegValue $script:wu 'ProductVersion' 'String' 'Windows 11'; Set-DosRegValue $script:wu 'TargetReleaseVersionInfo' 'String' '25H2'
        Set-DosRegValue 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching' 'SearchOrderConfig' 'DWord' 0
        Set-DosRegValue $push 'ToastEnabled' 'DWord' 0; Set-DosRegValue $apps 'LetAppsRunInBackground' 'DWord' 2
        Set-DosRegValue 'HKLM\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled' 'DWord' 0
        Set-Svc 'WSearch' 4
        $global:DosTasks['\Microsoft\Windows\Maps\MapsUpdateTask'] = @{ State = 'Disabled'; Protected = $false }
        Set-Content -LiteralPath (Join-Path $script:sb.Undo 'power-plan-before.txt') -Value '381b4222-f694-41f0-9685-ff5bb260df2e'
        Set-Options @('svc-search', 'svc-basic', 'updates-no-feature', 'updates-no-drivers', 'ui-no-notifications', 'bg-apps', 'hibernate-off', 'power-plan')
        $out = Update-DomainOS @('install-scheduler')
        foreach ($n in 'TargetReleaseVersion', 'ProductVersion', 'TargetReleaseVersionInfo') { Has $script:wu $n | Should -BeFalse -Because "the pin goes ($n; 25H2 is what 2.2.x wrote) $out" }
        Get-DosRegValue 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching' 'SearchOrderConfig' | Should -Be 1
        Get-DosRegValue $push 'ToastEnabled' | Should -Be 1
        Has $apps 'LetAppsRunInBackground' | Should -BeFalse
        Svc 'WSearch' | Should -Be 2
        $global:DosTasks['\Microsoft\Windows\Maps\MapsUpdateTask'].State | Should -Be 'Ready'
        $global:DosTools | Should -Contain 'powercfg /hibernate on'
        @($global:DosTools | Where-Object { $_ -like '*Set-PowerPlan.ps1 -Restore -KeepOther' }).Count | Should -Be 1
    }

    It 'an option that was never ticked is not touched: search the user switched off himself stays off' {
        Save-TestState @('2.5.0') @() @([ordered]@{ name = 'WSearch'; start = 2; running = $true }, [ordered]@{ name = 'Spooler'; start = 2; running = $true })
        Set-Svc 'WSearch' 4; Set-Svc 'Spooler' 4
        Set-Options $script:defaults
        $null = Update-DomainOS $script:defaults
        Svc 'WSearch' | Should -Be 4
        Svc 'Spooler' | Should -Be 4 -Because 'no version that switched printing off (before 1.5.9) was applied here'
    }

    It 'services of 1.5.x and 2.2.x (printing, MapsBroker) come back once; switched off by the user later they stay off' {
        Save-TestState @('1.5.8', '2.2.4') @() @([ordered]@{ name = 'Spooler'; start = 2; running = $true }, [ordered]@{ name = 'MapsBroker'; start = 2; running = $false }, [ordered]@{ name = 'DPS'; start = 2; running = $true })
        foreach ($n in 'Spooler', 'MapsBroker', 'DPS') { Set-Svc $n 4 }
        Set-Options $script:defaults
        $null = Update-DomainOS $script:defaults
        foreach ($n in 'Spooler', 'MapsBroker', 'DPS') { Svc $n | Should -Be 2 -Because $n }
        foreach ($n in 'Spooler', 'DPS') { Set-Svc $n 4 }                      # the user's own choice now
        $null = Update-DomainOS $script:defaults
        foreach ($n in 'Spooler', 'DPS') { Svc $n | Should -Be 4 -Because "$n was put back once already" }
    }

    It 'an install that stops right after the options were recorded does not lose what has to be put back' {
        Save-TestState @('2.5.10') @() @([ordered]@{ name = 'WSearch'; start = 2; running = $true })
        Set-Svc 'WSearch' 4
        Set-Options ($script:defaults + 'svc-search')
        $null = Update-DomainOS $script:defaults -StopAfterOptions
        Svc 'WSearch' | Should -Be 4
        $null = Update-DomainOS $script:defaults
        Svc 'WSearch' | Should -Be 2
    }

    It 'administrator prompt, <name>: <before> before Domain OS, <now> now -> <want>' -TestCases @(
        @{ name = 'update, 3 is ours (2.2.6-2.5.10)'; versions = @('2.5.10'); before = 5; now = 3; on = @(); want = 5 }
        @{ name = 'update, 3 is ours, nothing was set before'; versions = @('2.3.0'); before = $null; now = 3; on = @(); want = 5 }
        @{ name = 'update, 3 is the original'; versions = @('2.5.10'); before = 3; now = 3; on = @(); want = 3 }
        @{ name = 'update, 3 is ours over a stricter own value'; versions = @('2.5.10'); before = 2; now = 3; on = @(); want = 2 }
        @{ name = 'tick on, then off'; versions = @('2.5.10'); before = 5; now = 0; on = @('uac-no-prompt'); want = 5 }
        @{ name = 'tick on, then off, stricter before'; versions = @('2.5.10'); before = 1; now = 0; on = @('uac-no-prompt'); want = 1 }
        @{ name = 'tick on, then off, 0 before already'; versions = @('2.5.10'); before = 0; now = 0; on = @('uac-no-prompt'); want = 0 }
        @{ name = 'last install ticked, 3 set by the user since'; versions = @('2.5.10'); before = 5; now = 3; on = @('uac-no-prompt'); want = 3 }
        @{ name = 'not ticked before, 0 set by somebody else'; versions = @('2.5.10'); before = 5; now = 0; on = @(); want = 0 }
        @{ name = 'own stricter value set after the install'; versions = @('2.5.10'); before = 5; now = 2; on = @(); want = 2 }
        @{ name = '3 with a version that never wrote it'; versions = @('2.1.1'); before = 5; now = 3; on = @(); want = 3 }
        @{ name = '2.2.4 wrote 5 over a stricter own value'; versions = @('2.2.4'); before = 2; now = 5; on = @(); want = 2 }
        @{ name = 'the saved original could not be read'; versions = @('2.5.10'); before = 'unreadable'; now = 3; on = @(); want = 3 }
    ) {
        $k = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
        $e = if ($before -eq 'unreadable') { [ordered]@{ path = $k; name = 'ConsentPromptBehaviorAdmin'; exists = $null; unreadable = $true } } else { Reg $k 'ConsentPromptBehaviorAdmin' $before }
        Save-TestState $versions @($e)
        Set-DosRegValue $k 'ConsentPromptBehaviorAdmin' 'DWord' $now
        Set-DosRegValue $k 'PromptOnSecureDesktop' 'DWord' 0
        Set-Options ($script:defaults + $on)
        $out = Update-DomainOS $script:defaults
        Get-DosRegValue $k 'ConsentPromptBehaviorAdmin' | Should -Be $want -Because $out
        Get-DosRegValue $k 'PromptOnSecureDesktop' | Should -Be 0 -Because 'no version ever wrote it'
        if ($want -eq $now -and $now -ne 5) { $out | Should -Match 'Administrator prompt: .*left as it is' }
    }

    It 'administrator prompt: fresh install with <now> and no tick: left alone and logged' -TestCases @(@{ now = 2 }, @{ now = 3 }, @{ now = 0 }) {
        $k = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
        Set-DosRegValue $k 'ConsentPromptBehaviorAdmin' 'DWord' $now
        $out = Update-DomainOS $script:defaults
        Get-DosRegValue $k 'ConsentPromptBehaviorAdmin' | Should -Be $now
        $out | Should -Match 'Administrator prompt: .*left as it is'
    }

    It 'administrator prompt: put right once; a 3 the user sets afterwards stays on the next update' {
        $k = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
        Save-TestState @('2.5.10') @((Reg $k 'ConsentPromptBehaviorAdmin' 5))
        Set-DosRegValue $k 'ConsentPromptBehaviorAdmin' 'DWord' 3
        Set-Options $script:defaults
        $global:DosRegProtected = @($k.ToLower())
        (Update-DomainOS $script:defaults) | Should -Match 'NOT PUT BACK: the administrator prompt'
        $global:DosRegProtected = @()
        $null = Update-DomainOS $script:defaults
        Get-DosRegValue $k 'ConsentPromptBehaviorAdmin' | Should -Be 5 -Because 'the first try was refused, the second is not'
        Set-DosRegValue $k 'ConsentPromptBehaviorAdmin' 'DWord' 3
        $null = Update-DomainOS $script:defaults
        Get-DosRegValue $k 'ConsentPromptBehaviorAdmin' | Should -Be 3
    }

    It 'what Windows refuses is kept for the next install, named in the log, and the install goes on' {
        Save-TestState @('2.5.10') @() @([ordered]@{ name = 'WSearch'; start = 2; running = $true })
        Set-Svc 'WSearch' 4
        $global:DosRegProtected = @('hklm\system\currentcontrolset\services\wsearch')
        Set-Options ($script:defaults + 'svc-search')
        $out = Update-DomainOS $script:defaults
        $out | Should -Match 'NOT PUT BACK: service WSearch'
        $out | Should -Not -MatchExactly 'FAILED'
        $global:DosRegProtected = @()
        $null = Update-DomainOS $script:defaults
        Svc 'WSearch' | Should -Be 2
    }

    It 'the look of 2.5.8 and the removed components: the right scripts run, per account part as the user' {
        Save-TestState @('2.5.8')
        New-Item -ItemType Directory -Force -Path (Join-Path $script:sb.Undo 'Wallpaper/tester') | Out-Null
        Set-Content -LiteralPath (Join-Path $script:sb.Undo 'Wallpaper/tester/state.json') -Value '{}'
        foreach ($f in 'appearance.json', 'capabilities.json') { Set-Content -LiteralPath (Join-Path $script:sb.Undo $f) -Value '{}' }
        Set-DosRegValue 'HKCU\Control Panel\Desktop' 'Wallpaper' 'String' 'C:\Users\tester\AppData\Roaming\Microsoft\Windows\Themes\TranscodedWallpaper'
        Set-Options @('theme-light', 'cap-no-face', 'cap-no-fax')
        $null = Update-DomainOS @('ui-dark', 'cap-no-fax')
        $t = $global:DosTools -join "`n"
        $t | Should -Match 'Set-Appearance\.ps1 -Restore'
        $t | Should -Match 'Set-Capabilities\.ps1 -Restore -Group Face'
        $t | Should -Not -Match '-Group FaxScan' -Because 'that option is still ticked'
        $t | Should -Match 'Set-Wallpapers\.ps1 -Restore -KeepOther' -Because 'theme-light was the wallpaper option of 2.5.8'
    }

    It 'app marks: those of versions up to 2.2.x for kept apps go, a mark from before Domain OS stays' {
        foreach ($m in $script:kept) { New-DosRegKey "$($script:mark)\$m" }
        Save-TestState @('2.2.4') @() @() @() @{ deprovisioned = @($script:kept[0]) }
        $null = Update-DomainOS $script:defaults
        Test-DosRegKey "$($script:mark)\$($script:kept[0])" | Should -BeTrue
        foreach ($m in $script:kept | Select-Object -Skip 1) { Test-DosRegKey "$($script:mark)\$m" | Should -BeFalse -Because $m }
    }

    It 'a fresh install records the marks that are there and puts nothing back' {
        New-DosRegKey "$($script:mark)\$($script:kept[0])"
        Set-Svc 'WSearch' 4
        $null = Update-DomainOS $script:defaults
        $s = Get-Content -Raw (Join-Path $script:sb.Undo 'state.json') | ConvertFrom-Json
        @($s.deprovisioned) | Should -Be @($script:kept[0])
        Test-DosRegKey "$($script:mark)\$($script:kept[0])" | Should -BeTrue
        Svc 'WSearch' | Should -Be 4
        $global:DosTools.Count | Should -Be 0
    }

    It 'firewall values moved from ControlSet001 to CurrentControlSet: the original is the one saved for the old path' {
        $tail = 'Services\SharedAccess\Parameters\FirewallPolicy\PublicProfile'
        Save-TestState @('2.5.10') @((Reg "HKLM\SYSTEM\ControlSet001\$tail" 'DisableNotifications' 0))
        Set-DosRegValue 'HKLM\SYSTEM\Select' 'Current' 'DWord' 1
        foreach ($c in 'ControlSet001', 'CurrentControlSet') { Set-DosRegValue "HKLM\SYSTEM\$c\$tail" 'DisableNotifications' 'DWord' 1 }
        $null = Update-DomainOS $script:defaults
        $s = Get-Content -Raw (Join-Path $script:sb.Undo 'state.json') | ConvertFrom-Json
        ($s.registry | Where-Object { $_.path -eq "HKLM\SYSTEM\CurrentControlSet\$tail" -and $_.name -eq 'DisableNotifications' }).data | Should -Be 0
        Get-DosRegValue "HKLM\SYSTEM\ControlSet001\$tail" 'DisableNotifications' | Should -Be 1 -Because 'the install does not switch the firewall around'
        # another control set in use: the old version wrote to the wrong place, so what is there now is the original
        Remove-Item -LiteralPath (Join-Path $script:sb.Undo 'state.json'), (Join-Path $script:sb.Undo 'state.original.json')
        Save-TestState @('2.5.10') @((Reg "HKLM\SYSTEM\ControlSet001\$tail" 'DisableNotifications' 0))
        Set-DosRegValue 'HKLM\SYSTEM\Select' 'Current' 'DWord' 2
        Set-DosRegValue "HKLM\SYSTEM\CurrentControlSet\$tail" 'DisableNotifications' 'DWord' 5
        $null = Update-DomainOS $script:defaults
        $s = Get-Content -Raw (Join-Path $script:sb.Undo 'state.json') | ConvertFrom-Json
        ($s.registry | Where-Object { $_.path -eq "HKLM\SYSTEM\CurrentControlSet\$tail" -and $_.name -eq 'DisableNotifications' }).data | Should -Be 5
    }

    It 'another account than the one that made the first install: its per-user settings are not touched' {
        Save-TestState @('2.5.8') @((Reg 'HKCU\Software\Microsoft\Windows\DWM' 'AccentColor' 123)) @() @() @{ user = 'PC\someone' }
        Set-DosRegValue 'HKCU\Software\Microsoft\Windows\DWM' 'AccentColor' 'DWord' (ConvertFrom-Text 'DWord' '4285951592')
        $null = Update-DomainOS $script:defaults
        Get-DosRegValue 'HKCU\Software\Microsoft\Windows\DWM' 'AccentColor' | Should -Be (ConvertFrom-Text 'DWord' '4285951592')
    }
}

Describe 'Undo after an update from any published version' {
    BeforeEach {
        Reset-DosWorld
        $script:sb = New-DosSandbox
        $r = Invoke-DosScript (Join-Path $script:sb.Exe 'Install-DomainOS.ps1') @{ Part = 'Tools' }
        if ($r.Code -ne 0) { throw $r.Out }
        $script:undo = Join-Path $script:sb.Exe 'Undo-DomainOS.ps1'
        Enable-DosSystemRunner
    }
    AfterEach { Remove-DosSandbox $script:sb }

    It 'a state with everything any version ever touched (tests/data/touched-ever.txt) is put back completely' {
        $reg = @(); $svc = @(); $tasks = @(); $n = 0
        foreach ($l in Get-Content -LiteralPath (Join-Path $global:DosRepo 'tests/data/touched-ever.txt') -Encoding UTF8) {
            if (-not $l -or $l.StartsWith('#')) { continue }
            $k, $rest = $l -split '\|', 2
            switch ($k) {
                'R' { $i = $rest.LastIndexOf('|'); $p = $rest.Substring(0, $i); $v = $rest.Substring($i + 1); $n++
                      if ($n % 2) { $reg += Reg $p $v $null } else { $reg += Reg $p $v 41 }
                      Set-DosRegValue $p $v 'DWord' 99 }
                'S' { Set-DosRegValue "HKLM\SYSTEM\CurrentControlSet\Services\$rest" 'Start' 'DWord' 4; $svc += [ordered]@{ name = $rest; start = 3; running = $false } }
                'T' { $global:DosTasks[$rest] = @{ State = 'Disabled'; Protected = $false }; $tasks += [ordered]@{ path = $rest; enabled = $true } }
            }
        }
        Save-TestState @('1.5.8', '2.2.4', '2.5.8', '2.5.11') $reg $svc $tasks
        $r = Invoke-DosScript $script:undo
        $r.Out | Should -Not -Match '(?m)^Skipped '
        $r.Code | Should -Be 0 -Because (($r.Out -split "`n" | Where-Object { $_ -cmatch 'FAILED|Skipped' }) -join "`n")
        foreach ($e in $reg) {
            if ($e.exists) { Get-DosRegValue $e.path $e.name | Should -Be 41 -Because "$($e.path)\$($e.name)" } else { Has $e.path $e.name | Should -BeFalse -Because "$($e.path)\$($e.name)" }
        }
        foreach ($s in $svc) { Svc $s.name | Should -Be 3 -Because $s.name }
        foreach ($t in $tasks) { $global:DosTasks[$t.path].State | Should -Be 'Ready' -Because $t.path }
    }

    It 'app marks from before the first install stay, the marks Domain OS set go' {
        $k = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\Deprovisioned'
        foreach ($m in 'Microsoft.BingNews_8wekyb3d8bbwe', 'Microsoft.Copilot_8wekyb3d8bbwe') { New-DosRegKey "$k\$m" }
        Save-TestState @('2.5.11') @() @() @() @{ deprovisioned = @('Microsoft.Copilot_8wekyb3d8bbwe') }
        $r = Invoke-DosScript $script:undo
        $r.Code | Should -Be 0 -Because $r.Out
        Test-DosRegKey "$k\Microsoft.BingNews_8wekyb3d8bbwe" | Should -BeFalse
        Test-DosRegKey "$k\Microsoft.Copilot_8wekyb3d8bbwe" | Should -BeTrue
    }
}
