# Run-Setup.ps1 (Domain OS Setup without AME Wizard) with a plan of its own per test: it changes real PCs as TrustedInstaller,
# so Halt, conditions, accounts, the hives it loads, refused keys, services and apps are run here, not only a dry run.
BeforeAll {
    . (Join-Path $PSScriptRoot 'Harness.ps1')
    $script:realDrive = $env:SystemDrive
    $script:user = 'S-1-5-21-1-2-3-1001'; $script:work = 'S-1-12-1-11-22-33-44'
    # cmd.exe /c "reg.exe load|unload|delete ...": recorded; "load" makes the hive appear, unless the file is in use.
    function global:cmd.exe {
        $line = [string]$args[1]
        $global:DosCmd.Add($line)
        $global:LASTEXITCODE = 0
        if ($line -match 'reg\.exe load "HKU\\([^"]+)" "([^"]+)"') {
            if ($global:DosHiveBusy) { $global:LASTEXITCODE = 1 } else { New-DosRegKey "HKEY_USERS\$($Matches[1])" }
        } elseif ($line -match 'reg\.exe unload "HKU\\([^"]+)"') { $k = "hkey_users\$($Matches[1])".ToLower(); foreach ($x in @($global:DosReg.Keys)) { if ($x -eq $k -or $x.StartsWith($k + '\')) { $global:DosReg.Remove($x) } } }
    }
    # DomainOS-Setup.exe --ti: the command it would run as TrustedInstaller, with the exit code of the test
    function global:Start-Process {
        [CmdletBinding()] param([Parameter(Position = 0)][string]$FilePath, $ArgumentList, [switch]$Wait, [switch]$PassThru, [string]$WindowStyle, [string]$Verb)
        $global:DosStarted.Add([pscustomobject]@{ FilePath = $FilePath; ArgumentList = [string]$ArgumentList; Verb = $Verb })
        return [pscustomobject]@{ ExitCode = $global:DosTiCode }
    }
    function global:Stop-Service { [CmdletBinding()] param([string]$Name, [switch]$Force) $global:DosCalls.Add("Stop-Service $Name"); $global:DosServices[$Name] = 'Stopped' }
    function global:Get-AppxPackage { [CmdletBinding()] param([switch]$AllUsers, [string]$Name) $global:DosCalls.Add('Get-AppxPackage'); $global:DosAppx | ForEach-Object { [pscustomobject]@{ Name = $_; PackageFamilyName = "${_}_8wekyb3d8bbwe"; PackageFullName = "${_}_1.0_x64__8wekyb3d8bbwe" } } }
    function global:Get-AppxProvisionedPackage { [CmdletBinding()] param([switch]$Online) $global:DosCalls.Add('Get-AppxProvisionedPackage'); $global:DosAppx | ForEach-Object { [pscustomobject]@{ DisplayName = $_; PackageName = "${_}_1.0_neutral" } } }
    function global:Remove-AppxPackage { [CmdletBinding()] param([string]$Package, [switch]$AllUsers) $global:DosCalls.Add("Remove-AppxPackage $Package") }
    function global:Remove-AppxProvisionedPackage { [CmdletBinding()] param([switch]$Online, [string]$PackageName) $global:DosCalls.Add("Remove-AppxProvisionedPackage $PackageName") }

    function script:Reg([string]$Path, [string]$Value, [string]$Data, [hashtable]$More = @{}) { $h = [ordered]@{ kind = 'registryValue'; src = 'test.yml:1'; path = $Path; value = $Value; data = $Data; type = 'REG_DWORD' }; foreach ($k in $More.Keys) { $h[$k] = $More[$k] }; return $h }
    # A program of our own as the signed-in user that ends with the given code.
    function script:Run([int]$Code, [hashtable]$More = @{}) { $h = [ordered]@{ kind = 'run'; src = 'test.yml:2'; exe = $global:DosPsExe; args = "-NoProfile -NonInteractive -Command exit $Code"; runas = 'currentUserElevated'; wait = 'true' }; foreach ($k in $More.Keys) { $h[$k] = $More[$k] }; return $h }
    function script:Invoke-Plan([object[]]$Actions, [string]$Options = '', [string]$Sid = $script:user, [switch]$NoHelper) {
        $plan = Join-Path $script:sb.Root 'plan.json'
        [ordered]@{ version = 'test'; actions = $Actions } | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $plan -Encoding UTF8
        $p = @{ Plan = $plan; Options = $Options; UserSid = $Sid }
        if (-not $NoHelper) { $p.Helper = Join-Path $script:sb.Root 'helper.exe'; Set-Content -LiteralPath $p.Helper -Value 'x' }
        $r = Invoke-DosScript $script:rs $p
        $r | Add-Member -NotePropertyName Progress -NotePropertyValue (Get-Content -Raw (Join-Path $script:sb.Data 'Setup/progress.json') | ConvertFrom-Json)
        return $r
    }
}
AfterAll { $env:SystemDrive = $script:realDrive; Remove-Item -LiteralPath Function:\cmd.exe, Function:\Set-Service, Function:\Stop-Service, Function:\Remove-AppxPackage, Function:\Remove-AppxProvisionedPackage, Function:\Get-AppxProvisionedPackage -ErrorAction SilentlyContinue }

Describe 'Run-Setup.ps1' {
    BeforeEach {
        Reset-DosWorld
        $script:sb = New-DosSandbox
        $global:DosCmd = New-Object System.Collections.Generic.List[string]; $global:DosTiCode = 0; $global:DosHiveBusy = $false
        Set-DosRegValue 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'CurrentBuild' 'String' '26300'
        New-DosRegKey "HKEY_USERS\$($script:user)"; New-DosRegKey 'HKEY_USERS\S-1-5-18'; New-DosRegKey "HKEY_USERS\$($script:user)_Classes"
        # the Default profile's registry file, and the three registry roots in the fake registry
        $env:SystemDrive = $script:sb.Root
        New-Item -ItemType Directory -Force -Path (Join-Path $script:sb.Root 'Users/Default') | Out-Null
        Set-Content -LiteralPath (Join-Path $script:sb.Root 'Users/Default/NTUSER.DAT') -Value 'hive'
        $script:rs = Join-Path $script:sb.Exe 'Run-Setup.ps1'
        $t = [IO.File]::ReadAllText($script:rs)
        ([regex]::Matches($t, '\[Microsoft\.Win32\.Registry\]::(LocalMachine|Users)')).Count | Should -Be 3
        $t = $t.Replace('[Microsoft.Win32.Registry]::LocalMachine', '$global:DosRegRoot.Hive(''HKLM'')').Replace('[Microsoft.Win32.Registry]::Users', '$global:DosRegRoot.Hive(''HKEY_USERS'')')
        [IO.File]::WriteAllText($script:rs, $t, (New-Object Text.UTF8Encoding($true)))
        $global:DosScWorks = $true
        function global:Set-Service { [CmdletBinding()] param([string]$Name, [string]$StartupType)
            $global:DosCalls.Add("Set-Service $Name $StartupType")
            if (-not $global:DosScWorks) { throw 'access denied' }
            Set-DosRegValue "HKLM\SYSTEM\CurrentControlSet\Services\$Name" 'Start' 'DWord' @{ Automatic = 2; Manual = 3; Disabled = 4 }[$StartupType]
        }
    }
    AfterEach { Remove-DosSandbox $script:sb }

    It 'a step with "!0: Halt" stops the install whatever errorAction says: exit 1, nothing after it runs, the window is told why' {
        $r = Invoke-Plan @((Reg 'HKLM\SOFTWARE\A' 'one' '1'), (Run 3 @{ handleExitCodes = @{ '!0' = 'Halt' }; errorAction = 'Ignore' }), (Reg 'HKLM\SOFTWARE\A' 'two' '2'))
        $r.Code | Should -Be 1 -Because $r.Out
        Get-DosRegValue 'HKLM\SOFTWARE\A' 'one' | Should -Be 1
        Get-DosRegValue 'HKLM\SOFTWARE\A' 'two' | Should -BeNullOrEmpty
        $r.Progress.state | Should -Be 'halted'
        $r.Progress.error | Should -Match 'test\.yml:2 \(run\): HALT: exit code 3'
    }

    It 'exit code <code> with <key>: <what> -> halted <halted>, warnings <warn>' -TestCases @(
        @{ code = 0; key = '!0'; what = 'Halt'; halted = $false; warn = 0 }
        @{ code = 5; key = '>=1'; what = 'Halt'; halted = $true; warn = 0 }
        @{ code = 5; key = '<5'; what = 'Halt'; halted = $false; warn = 0 }
        @{ code = 1; key = '!0'; what = 'Log'; halted = $false; warn = 0 }
        @{ code = 1; key = '1'; what = 'Error'; halted = $false; warn = 1 }
    ) {
        $r = Invoke-Plan @((Run $code @{ handleExitCodes = @{ $key = $what } }))
        $r.Code | Should -Be ([int]$halted) -Because $r.Out
        $r.Progress.warnings | Should -Be $warn
        $r.Progress.state | Should -Be $(if ($halted) { 'halted' } else { 'done' })
    }

    It 'option, "!option", a list of options and builds: only what applies is done' {
        $r = Invoke-Plan @((Reg 'HKLM\SOFTWARE\C' 'on' '1' @{ option = 'a' }), (Reg 'HKLM\SOFTWARE\C' 'off' '1' @{ option = 'b' }), (Reg 'HKLM\SOFTWARE\C' 'notA' '1' @{ option = '!a' }), (Reg 'HKLM\SOFTWARE\C' 'notB' '1' @{ option = '!b' }),
            (Reg 'HKLM\SOFTWARE\C' 'list' '1' @{ options = @('b', 'a') }), (Reg 'HKLM\SOFTWARE\C' 'build' '1' @{ builds = @('26300') }), (Reg 'HKLM\SOFTWARE\C' 'other' '1' @{ builds = @('26200') })) 'a,c'
        $r.Code | Should -Be 0 -Because $r.Out
        @((Get-DosRegValues 'HKLM\SOFTWARE\C').Keys | Sort-Object) | Should -Be @('build', 'list', 'notB', 'on')
    }

    It 'HKCU goes to every account (a work account, S-1-12-1, too) and to the Default profile, which is unloaded at the end' {
        New-DosRegKey "HKEY_USERS\$($script:work)"
        $seen = New-Object System.Collections.Generic.List[string]
        $r = Invoke-Plan @((Reg 'HKCU\Software\U' 'v' '7'), (Reg 'HKCU\Software\U' 'w' '8')) '' $script:work
        $r.Code | Should -Be 0 -Because $r.Out
        $r.Progress.warnings | Should -Be 0 -Because $r.Out
        foreach ($sid in $script:user, $script:work) { Get-DosRegValue "HKEY_USERS\$sid\Software\U" 'v' | Should -Be 7 }
        Test-DosRegKey 'HKEY_USERS\S-1-5-18\Software\U' | Should -BeFalse
        Test-DosRegKey "HKEY_USERS\$($script:user)_Classes\Software\U" | Should -BeFalse
        @($global:DosCmd | Where-Object { $_ -like '*reg.exe load "HKU\DOS_Default"*' }).Count | Should -Be 1 -Because 'loaded once for the whole run'
        @($global:DosCmd | Where-Object { $_ -like '*reg.exe unload "HKU\DOS_Default"*' }).Count | Should -Be 1
        $r.Out | Should -Match 'HKCU values go to: .*DOS_Default'
    }

    It 'the signed-in account is not loaded: each per-user step is a warning, the rest is done' {
        $r = Invoke-Plan @((Reg 'HKCU\Software\U' 'v' '7'), (Reg 'HKLM\SOFTWARE\A' 'one' '1')) '' $script:work
        $r.Code | Should -Be 0
        $r.Progress.warnings | Should -Be 1
        $r.Out | Should -Match 'is not loaded'
        Get-DosRegValue 'HKLM\SOFTWARE\A' 'one' | Should -Be 1
    }

    It 'the Default profile is in use: the accounts still get their values' {
        $global:DosHiveBusy = $true
        $r = Invoke-Plan @((Reg 'HKCU\Software\U' 'v' '7'))
        $r.Code | Should -Be 0
        Get-DosRegValue "HKEY_USERS\$($script:user)\Software\U" 'v' | Should -Be 7
        Test-DosRegKey 'HKEY_USERS\DOS_Default' | Should -BeFalse
    }

    It 'a key administrators may not write is written as TrustedInstaller; a refusal there is a warning' {
        $global:DosRegProtected = @('hklm\software\locked')
        $r = Invoke-Plan @((Reg 'HKLM\SOFTWARE\Locked' 'v' '9'))
        $r.Code | Should -Be 0 -Because $r.Out
        $r.Progress.warnings | Should -Be 0
        $global:DosStarted[0].ArgumentList | Should -Match '--ti .*reg\.exe" add "HKLM\\SOFTWARE\\Locked" /v "v" /t REG_DWORD /d "9" /f'
        $global:DosTiCode = 1
        (Invoke-Plan @((Reg 'HKLM\SOFTWARE\Locked' 'v' '9'))).Progress.warnings | Should -Be 1
    }

    It 'a service set back to automatic is started at once; one that runs is left alone; one that cannot start is no failure' {
        $act = @([ordered]@{ kind = 'service'; src = 't:1'; name = 'SysMain'; operation = 'change'; startup = '2' })
        Set-DosRegValue 'HKLM\SYSTEM\CurrentControlSet\Services\SysMain' 'Start' 'DWord' 4; $global:DosServices['SysMain'] = 'Stopped'
        $r = Invoke-Plan $act
        $r.Code | Should -Be 0 -Because $r.Out
        $global:DosServices['SysMain'] | Should -Be 'Running' -Because $r.Out
        Get-DosRegValue 'HKLM\SYSTEM\CurrentControlSet\Services\SysMain' 'Start' | Should -Be 2
        $global:DosCalls.Clear(); $null = Invoke-Plan $act
        $global:DosCalls | Should -Not -Contain 'Start-Service SysMain'
        $global:DosServices['SysMain'] = 'Stopped'; $keep = ${function:Start-Service}
        try {
            function global:Start-Service { [CmdletBinding()] param([string]$Name) throw 'the dependency service does not exist' }
            $r = Invoke-Plan $act
        } finally { Set-Item -LiteralPath Function:global:Start-Service -Value $keep }
        $r.Code | Should -Be 0 -Because $r.Out
        $r.Progress.warnings | Should -Be 0 -Because $r.Out
    }

    It 'a service is disabled through the service manager; when that does not work, through the registry' {
        Set-DosRegValue 'HKLM\SYSTEM\CurrentControlSet\Services\WSearch' 'Start' 'DWord' 2
        $acts = @([ordered]@{ kind = 'service'; src = 't:1'; name = 'WSearch'; operation = 'change'; startup = '4' }, [ordered]@{ kind = 'service'; src = 't:2'; name = 'WSearch'; operation = 'stop' }, [ordered]@{ kind = 'service'; src = 't:3'; name = 'NotHere'; operation = 'change'; startup = '4' })
        $r = Invoke-Plan $acts
        $r.Code | Should -Be 0 -Because $r.Out
        $r.Progress.warnings | Should -Be 0 -Because $r.Out
        $global:DosCalls | Should -Contain 'Set-Service WSearch Disabled'
        [array]::IndexOf($global:DosCalls.ToArray(), 'Set-Service WSearch Disabled') | Should -BeLessThan ([array]::IndexOf($global:DosCalls.ToArray(), 'Stop-Service WSearch'))
        Get-DosRegValue 'HKLM\SYSTEM\CurrentControlSet\Services\WSearch' 'Start' | Should -Be 4
        Set-DosRegValue 'HKLM\SYSTEM\CurrentControlSet\Services\WSearch' 'Start' 'DWord' 2
        $global:DosScWorks = $false
        $null = Invoke-Plan $acts
        Get-DosRegValue 'HKLM\SYSTEM\CurrentControlSet\Services\WSearch' 'Start' | Should -Be 4
        Test-DosRegKey 'HKLM\SYSTEM\CurrentControlSet\Services\NotHere' | Should -BeFalse
    }

    It 'apps: the two lists are read once for all app steps, installed and provisioned copies go' {
        $global:DosAppx = @('Microsoft.BingNews', 'MSTeams', 'Microsoft.WindowsStore')
        $r = Invoke-Plan @([ordered]@{ kind = 'appx'; src = 't:1'; name = 'Microsoft.BingNews*'; type = 'family' }, [ordered]@{ kind = 'appx'; src = 't:2'; name = 'MSTeams*'; type = 'family' }, [ordered]@{ kind = 'appx'; src = 't:3'; name = 'Nothing*'; type = 'family' })
        $r.Code | Should -Be 0 -Because $r.Out
        @($global:DosCalls | Where-Object { $_ -eq 'Get-AppxPackage' }).Count | Should -Be 1
        @($global:DosCalls | Where-Object { $_ -eq 'Get-AppxProvisionedPackage' }).Count | Should -Be 1
        $global:DosCalls | Should -Contain 'Remove-AppxPackage Microsoft.BingNews_1.0_x64__8wekyb3d8bbwe'
        $global:DosCalls | Should -Contain 'Remove-AppxProvisionedPackage MSTeams_1.0_neutral'
        $global:DosCalls | Where-Object { $_ -like '*WindowsStore*' } | Should -BeNullOrEmpty
    }

    It 'the real plan: every action kind is known and the last two steps are the check and the "applied" line' {
        $doc = Get-Content -Raw -Encoding UTF8 (Join-Path $script:sb.Exe 'setup-plan.json') | ConvertFrom-Json
        $text = [IO.File]::ReadAllText($script:rs)
        foreach ($k in @($doc.actions | ForEach-Object { $_.kind } | Select-Object -Unique)) { $text | Should -Match "'$k' \{" -Because "Run-Setup.ps1 must know $k" }
        $runs = @($doc.actions | Where-Object { $_.kind -eq 'run' })
        $runs[-2].args | Should -Match 'Check-DomainOS\.ps1" -AfterInstall'
        $runs[-1].args | Should -Match '-Part Finish'
    }
}

Describe 'Remove-OneDrive.ps1 and the Default profile' {
    BeforeEach {
        Reset-DosWorld
        $script:sb = New-DosSandbox
        $global:DosCmd = New-Object System.Collections.Generic.List[string]; $global:DosHiveBusy = $false
        $env:SystemDrive = $script:sb.Root
        New-Item -ItemType Directory -Force -Path (Join-Path $script:sb.Root 'Users/Default') | Out-Null
        Set-Content -LiteralPath (Join-Path $script:sb.Root 'Users/Default/NTUSER.DAT') -Value 'hive'
        $script:regCalls = New-Object System.Collections.Generic.List[string]
        $global:DosRegExe = $script:regCalls
        function global:reg.exe { $global:DosRegExe.Add("$args"); $global:LASTEXITCODE = 0 }
    }
    AfterEach { Remove-DosSandbox $script:sb; Remove-Item -LiteralPath Function:\reg.exe -ErrorAction SilentlyContinue }

    It 'during Domain OS Setup (HKU\DOS_Default is loaded) that hive is used, nothing is loaded or unloaded' {
        New-DosRegKey 'HKEY_USERS\DOS_Default'
        $r = Invoke-DosScript (Join-Path $script:sb.Exe 'Remove-OneDrive.ps1')
        $r.Code | Should -Be 0 -Because $r.Out
        $script:regCalls.Count | Should -Be 0
        @($global:DosCmd | Where-Object { $_ -like '*delete "HKU\DOS_Default\*OneDriveSetup*' }).Count | Should -Be 1
    }
    It 'otherwise the hive is loaded, the entry deleted and the hive unloaded' {
        $r = Invoke-DosScript (Join-Path $script:sb.Exe 'Remove-OneDrive.ps1')
        $r.Code | Should -Be 0 -Because $r.Out
        @($script:regCalls | ForEach-Object { ($_ -split ' ')[0] }) | Should -Be @('load', 'unload')
        @($global:DosCmd | Where-Object { $_ -like '*delete "HKU\DomainOS_Default\*OneDriveSetup*' }).Count | Should -Be 1
    }
}
