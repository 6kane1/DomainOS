# Check-DomainOS.ps1: its functions (taken from the script by PowerShell's own parser) over the fake registry, events and
# tasks. Read-only, honest: own choices are no failure, harmful values are named, what cannot be read is never "fine".
BeforeAll {
    . (Join-Path $PSScriptRoot 'Harness.ps1')
    $file = Join-Path $global:DosPlaybook 'Executables/Check-DomainOS.ps1'
    $tok = $null; $err = $null
    $ast = [Management.Automation.Language.Parser]::ParseFile($file, [ref]$tok, [ref]$err)
    $script:functions = @($ast.FindAll({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] }, $false) | Where-Object { @('Write-Log', 'Write-Section') -notcontains $_.Name } | ForEach-Object { $_.Extent.Text }) -join "`n"
    function script:New-Event([int]$Id, [string]$Provider, [datetime]$At, [hashtable]$Data = @{}, [string]$Message = '') {
        $e = [pscustomobject]@{ Id = $Id; ProviderName = $Provider; TimeCreated = $At; Message = $Message; LogName = 'System' }
        $xml = '<Event><EventData>' + (($Data.Keys | ForEach-Object { "<Data Name=`"$_`">$([Security.SecurityElement]::Escape([string]$Data[$_]))</Data>" }) -join '') + '</EventData></Event>'
        return ($e | Add-Member -MemberType ScriptMethod -Name ToXml -Value ([scriptblock]::Create("'$xml'")) -PassThru)
    }
    # Runs a piece of code with the check's functions and returns its results.
    function script:Invoke-Check([scriptblock]$Code, [switch]$AfterInstall) {
        . (Join-Path $script:sb.Exe 'DomainOS-Common.ps1')
        $Quick = $true; $here = $script:sb.Exe
        $script:Results = New-Object System.Collections.Generic.List[object]; $script:Notes = New-Object System.Collections.Generic.List[string]
        $hklm = $global:DosRegRoot.Hive('HKLM'); $script:UserHive = $global:DosRegRoot.Hive('HKCU')
        $build = '26300'; $script:Changed = 0; $script:OnPc = $true; $toolsDir = 'x'; $logDir = Join-Path $script:sb.Data 'Logs'
        $script:OptionsKnown = $true; $script:Selected = New-Object 'System.Collections.Generic.HashSet[string]'; foreach ($o in $script:options) { [void]$script:Selected.Add($o) }
        $history = [pscustomobject]@{ State = 'applied'; Version = 'x'; When = '' }
        $kindOf = @{ 'REG_SZ' = 'String'; 'REG_DWORD' = 'DWord' }
        $manifest = $script:manifest
        . ([scriptblock]::Create($script:functions))
        # programs are not started here
        function Invoke-Tool([string]$File, [string]$Arguments) { return [pscustomobject]@{ TimedOut = $false; ExitCode = 0; Output = [string]$script:toolOutput } }
        function Write-Host { }
        . $Code
        return $script:Results.ToArray()
    }
    function script:Find($Results, [string]$What) { return @($Results | Where-Object { $_.What -like $What }) }
}

Describe 'Check Domain OS' {
    BeforeEach {
        Reset-DosWorld; $script:sb = New-DosSandbox
        New-Item -ItemType Directory -Force -Path $script:sb.Undo | Out-Null
        $script:options = @(); $script:manifest = $null; $script:toolOutput = ''
        $global:DosEvents = @(); $global:DosEventError = ''
        function global:Get-WinEvent {
            [CmdletBinding()] param([hashtable]$FilterHashtable, [int]$MaxEvents)
            if ($global:DosEventError) { Write-Error $global:DosEventError -ErrorId 'Denied'; return }
            $hit = @($global:DosEvents | Where-Object { (-not $FilterHashtable.Id -or $FilterHashtable.Id -contains $_.Id) -and (-not $FilterHashtable.ProviderName -or $_.ProviderName -eq $FilterHashtable.ProviderName) })
            if ($hit.Count -eq 0) { Write-Error 'No events were found that match the specified selection criteria.' -ErrorId 'NoMatchingEventsFound'; return }
            $hit
        }
        function global:Get-CimInstance { [CmdletBinding()] param([Parameter(Position = 0)][string]$ClassName, [string]$Namespace, [string]$Filter, $OperationTimeoutSec) if ($global:DosCim.ContainsKey($ClassName)) { $global:DosCim[$ClassName] } else { Write-Error "no $ClassName here" } }
        $global:DosCim = @{}
    }
    AfterEach { Remove-DosSandbox $script:sb; Remove-Item -LiteralPath Function:\Get-WinEvent, Function:\Get-CimInstance, Function:\Get-ScheduledTaskInfo -ErrorAction SilentlyContinue }

    Context 'what the user changed himself' {
        BeforeEach {
            $themes = 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
            $script:manifest = [pscustomobject]@{ version = 'x'; items = @(
                [pscustomobject]@{ kind = 'registryValue'; file = 'Tasks/interface.yml'; line = 1; option = ''; builds = @(); check = 'user'; hive = 'HKCU'; path = "HKCU\$themes"; sub = $themes; value = 'AppsUseLightTheme'; type = 'REG_DWORD'; operation = 'add'; data = '0' }
                [pscustomobject]@{ kind = 'registryValue'; file = 'Tasks/privacy.yml'; line = 2; option = ''; builds = @(); check = 'fail'; hive = 'HKLM'; path = 'HKLM\SOFTWARE\P'; sub = 'SOFTWARE\P'; value = 'V'; type = 'REG_DWORD'; operation = 'add'; data = '1' }
                [pscustomobject]@{ kind = 'service'; file = 'Tasks/services.yml'; line = 3; option = 'svc-search'; builds = @(); check = 'fail'; name = 'WSearch'; operation = 'change'; startup = 4 }) }
            Set-DosRegValue "HKCU\$themes" 'AppsUseLightTheme' 'DWord' 1
            Set-DosRegValue 'HKLM\SOFTWARE\P' 'V' 'DWord' 0
            Set-DosRegValue 'HKLM\SYSTEM\CurrentControlSet\Services\WSearch' 'Start' 'DWord' 2
            $script:options = @('svc-search', 'power-plan'); $script:toolOutput = 'Power Scheme GUID: 381b4222-f694-41f0-9685-ff5bb260df2e (Balanced)'
        }
        It 'later: a light theme and another power plan are INFO, a policy that is gone stays FAIL, a service somebody enabled is WARN' {
            $r = Invoke-Check { Test-ExpectedState }
            (Find $r '*AppsUseLightTheme').Status | Should -Be 'INFO'
            (Find $r 'Active power plan').Status | Should -Be 'INFO'
            (Find $r 'HKLM\SOFTWARE\P\V').Status | Should -Be 'FAIL'
            (Find $r 'service WSearch start type').Status | Should -Be 'WARN'
            (Find $r '2 ordinary setting(s)*').Status | Should -Be 'INFO'
        }
        It 'right after the install the same differences are failures' {
            $r = Invoke-Check { Test-ExpectedState } -AfterInstall
            foreach ($w in '*AppsUseLightTheme', 'Active power plan', 'HKLM\SOFTWARE\P\V', 'service WSearch start type') { (Find $r $w).Status | Should -Be 'FAIL' -Because $w }
        }
        It 'expected.json marks the ordinary settings, and only those' {
            $items = (Get-Content -Raw -Encoding UTF8 (Join-Path $script:sb.Exe 'expected.json') | ConvertFrom-Json).items
            foreach ($n in 'AppsUseLightTheme', 'ToastEnabled', 'MouseSpeed', 'ShowTaskViewButton', 'ConsentPromptBehaviorAdmin') { @($items | Where-Object { $_.value -eq $n } | ForEach-Object { $_.check } | Select-Object -Unique) | Should -Be @('user') -Because $n }
            @($items | Where-Object { $_.check -eq 'user' -and $_.hive -eq 'HKLM' -and $_.kind -eq 'registryValue' -and $_.value -ne 'ConsentPromptBehaviorAdmin' }).Count | Should -Be 0
            @($items | Where-Object { $_.check -eq 'user' -and $_.path -like 'HKCU\Software\Policies\*' }).Count | Should -Be 0
        }
    }

    Context 'the tasks Domain OS needs' {
        BeforeEach {
            foreach ($f in 'upkeep.flag', 'keep.flag') { Set-Content -LiteralPath (Join-Path $script:sb.Undo $f) -Value x }
            function global:Get-ScheduledTaskInfo { [CmdletBinding()] param([string]$TaskPath, [string]$TaskName) [pscustomobject]@{ LastRunTime = $global:DosLastRun } }
            foreach ($n in 'Weekly upkeep', 'Keep after updates') { $global:DosTasks["\Domain OS\$n"] = @{ State = 'Ready'; Protected = $false; Actions = @([pscustomobject]@{ Execute = 'cmd.exe'; Arguments = '' }) } }
            function script:Tasks { Invoke-Check { function Add-Result([string]$Status, [string]$Area, [string]$What, [string]$Expected = '', [string]$Actual = '', [string]$Source = '', [string]$Advice = '') { $script:Results.Add([pscustomobject]@{ Status = $Status; Area = $Area; What = $What; Expected = $Expected; Actual = $Actual; Source = $Source; Advice = $Advice }) }; Test-DomainOSTasks } }
        }
        It 'a missing "Weekly upkeep" is a WARN that says what is not done any more' {
            $global:DosTasks.Remove('\Domain OS\Weekly upkeep'); $global:DosLastRun = Get-Date
            $w = @(Find (Tasks) '\Domain OS\Weekly upkeep' | Where-Object { $_.Status -eq 'WARN' })
            $w.Count | Should -Be 1
            $w[0].Advice | Should -Match 'not trimmed'
        }
        It 'last run: recent = PASS, 40 days ago = WARN, never but new = INFO, never for a month = WARN' {
            $global:DosLastRun = (Get-Date).AddDays(-3); (Find (Tasks) 'Weekly upkeep: last run').Status | Should -Be 'PASS'
            $global:DosLastRun = (Get-Date).AddDays(-40); (Find (Tasks) 'Weekly upkeep: last run').Status | Should -Be 'WARN'
            $global:DosLastRun = [datetime]'1999-11-30'; (Find (Tasks) 'Weekly upkeep: last run').Status | Should -Be 'INFO'
            (Get-Item -LiteralPath (Join-Path $script:sb.Undo 'upkeep.flag')).LastWriteTime = (Get-Date).AddDays(-60)
            (Find (Tasks) 'Weekly upkeep: last run').Status | Should -Be 'WARN'
        }
    }

    Context 'values other tools leave behind' {
        It '<name> = <data>: <status>' -TestCases @(
            @{ name = 'ThreadDpcEnable'; data = 0; status = 'WARN' }, @{ name = 'ThreadDpcEnable'; data = 1; status = '' }
            @{ name = 'EnablePerCpuClockTickScheduling'; data = 2; status = 'WARN' }, @{ name = 'EnablePerCpuClockTickScheduling'; data = 1; status = '' }
            @{ name = 'CacheAwareScheduling'; data = 0x3F; status = 'WARN' }, @{ name = 'CacheAwareScheduling'; data = 0x27; status = '' }
            @{ name = 'DisableLowQosTimerResolution'; data = 0; status = 'INFO' }, @{ name = 'GlobalTimerResolutionRequests'; data = 1; status = 'WARN' }
        ) {
            Set-DosRegValue 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' $name 'DWord' $data
            $r = Invoke-Check { Test-TweakLeftovers }
            [string](Find $r $name).Status | Should -Be $status
            if ($status -eq 'WARN') { (Find $r $name).Advice | Should -Match "reg delete .*$name" }
        }
        It 'small mouse and keyboard queues are a WARN, the default is not' {
            Set-DosRegValue 'HKLM\SYSTEM\CurrentControlSet\Services\mouclass\Parameters' 'MouseDataQueueSize' 'DWord' 16
            Set-DosRegValue 'HKLM\SYSTEM\CurrentControlSet\Services\kbdclass\Parameters' 'KeyboardDataQueueSize' 'DWord' 100
            $r = Invoke-Check { Test-TweakLeftovers }
            (Find $r 'MouseDataQueueSize').Status | Should -Be 'WARN'
            (Find $r 'KeyboardDataQueueSize').Count | Should -Be 0
        }
        It 'processor security workarounds: switched off = WARN, other values = INFO, default = PASS, unreadable is said' {
            $mm = 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management'
            (Find (Invoke-Check { Test-TweakLeftovers }) 'Processor security*').Status | Should -Be 'PASS'
            Set-DosRegValue $mm 'FeatureSettingsOverride' 'DWord' 3; Set-DosRegValue $mm 'FeatureSettingsOverrideMask' 'DWord' 3
            (Find (Invoke-Check { Test-TweakLeftovers }) 'Processor security*').Status | Should -Be 'WARN'
            Set-DosRegValue $mm 'FeatureSettingsOverride' 'DWord' 72
            (Find (Invoke-Check { Test-TweakLeftovers }) 'Processor security*').Status | Should -Be 'INFO'
            $global:DosRegDenied = @($mm.ToLower())
            $x = Find (Invoke-Check { Test-TweakLeftovers }) 'Processor security*'
            $x.Status | Should -Be 'SKIP'; $x.Actual | Should -Match 'cannot be read'
        }
        It 'the list of vulnerable drivers switched off is a WARN' {
            Set-DosRegValue 'HKLM\SYSTEM\CurrentControlSet\Control\CI\Config' 'VulnerableDriverBlocklistEnable' 'DWord' 0
            (Find (Invoke-Check { Test-TweakLeftovers }) "Windows' list of vulnerable drivers*").Status | Should -Be 'WARN'
        }
        It 'network boosters: two at once = WARN, one = PASS, not readable = SKIP' {
            $global:DosCim['Win32_BaseService'] = @([pscustomobject]@{ Name = 'ExitLagPmService' }, [pscustomobject]@{ Name = 'gunetfilter' })
            $x = Find (Invoke-Check { Test-TweakLeftovers }) 'Network boosters*'
            $x.Status | Should -Be 'WARN'; $x.Actual | Should -Be 'ExitLag, GearUP Booster'
            $global:DosCim['Win32_BaseService'] = @([pscustomobject]@{ Name = 'nfextlag' }, [pscustomobject]@{ Name = 'ndextlag' })
            (Find (Invoke-Check { Test-TweakLeftovers }) 'Network boosters*').Status | Should -Be 'PASS' -Because 'two parts of one booster'
            $global:DosCim.Remove('Win32_BaseService')
            (Find (Invoke-Check { Test-TweakLeftovers }) 'Network boosters*').Status | Should -Be 'SKIP'
        }
    }

    Context 'hardware and events' {
        BeforeEach { $global:DosServices['DPS'] = 'Running' }
        It 'WHEA: with the Diagnostic Policy Service off an empty log is not "fine"' {
            foreach ($state in 'Stopped', '') {
                if ($state) { $global:DosServices['DPS'] = $state } else { $global:DosServices.Remove('DPS') }
                $r = Invoke-Check { Test-Hardware }
                (Find $r 'Diagnostic Policy Service*').Status | Should -Be 'WARN'
                (Find $r 'Hardware errors (WHEA, 7 days)').Count | Should -Be 0
            }
            $global:DosEvents = @((New-Event 19 'Microsoft-Windows-WHEA-Logger' (Get-Date) @{ ApicId = 6 }))
            (Find (Invoke-Check { Test-Hardware }) 'Hardware errors: CPU*').Status | Should -Be 'WARN' -Because 'what was recorded before still counts'
        }
        It 'live dumps: new = WARN by component, old = INFO, none or no folder = PASS' {
            $saved = $env:SystemRoot
            try {
                $env:SystemRoot = Join-Path $script:sb.Data 'Win'
                (Find (Invoke-Check { Test-StabilityTraces }) 'Hangs without*').Status | Should -Be 'PASS'
                $d = Join-Path $env:SystemRoot 'LiveKernelReports'; New-Item -ItemType Directory -Force -Path (Join-Path $d 'WATCHDOG'), (Join-Path $d 'USBHUB3') | Out-Null
                foreach ($f in 'WATCHDOG/WATCHDOG-20261225-1010.dmp', 'WATCHDOG/WATCHDOG-20261225-1012.dmp', 'USBHUB3/USBHUB3-20260101-1010.dmp', 'NDIS-20261225-1010.dmp') { Set-Content -LiteralPath (Join-Path $d $f) -Value 'x' }
                (Get-Item -LiteralPath (Join-Path $d 'USBHUB3/USBHUB3-20260101-1010.dmp')).LastWriteTime = (Get-Date).AddDays(-60)
                $r = Invoke-Check { Test-StabilityTraces }
                $x = Find $r 'Hangs without*'; $x.Status | Should -Be 'WARN'; $x.Actual | Should -Match '2 x WATCHDOG, last \d{4}'; $x.Advice | Should -Match 'NDIS: network'; $x.Actual | Should -Match '1 x NDIS'; $x.Actual | Should -Not -Match 'USBHUB3'
                $x = Find $r 'Older live dumps'; $x.Status | Should -Be 'INFO'; $x.Actual | Should -Match '1 x USBHUB3'
            } finally { $env:SystemRoot = $saved }
        }
        It 'drives: errors, resets and Ntfs count; 129 of the time service and 153 of the graphics driver do not' {
            $now = Get-Date
            $global:DosEvents = @((New-Event 129 'Microsoft-Windows-Time-Service' $now), (New-Event 153 'nvlddmkm' $now), (New-Event 11 'nvlddmkm' $now))
            (Find (Invoke-Check { Test-StabilityTraces }) 'Drive errors*').Status | Should -Be 'PASS'
            $global:DosEvents = @((New-Event 129 'stornvme' $now), (New-Event 129 'storahci' $now), (New-Event 153 'disk' $now), (New-Event 140 'Microsoft-Windows-Ntfs' $now), (New-Event 55 'Ntfs' $now))
            $x = Find (Invoke-Check { Test-StabilityTraces }) 'Drive errors*'; $x.Status | Should -Be 'WARN'
            foreach ($w in 'stornvme 129', 'storahci 129', 'disk 153', 'Microsoft-Windows-Ntfs 140', 'Ntfs 55') { $x.Actual | Should -Match "1 x $w" }
            $global:DosEventError = 'Access is denied'
            $x = Find (Invoke-Check { Test-StabilityTraces }) 'Drive errors'; $x.Status | Should -Be 'WARN'; $x.Actual | Should -Match 'cannot be read'
        }
        It 'debugging modes: every one is named with its way back; NODEBUG and an empty VerifyDrivers are fine' {
            $c = 'HKLM\SYSTEM\CurrentControlSet\Control'; $mm = "$c\Session Manager\Memory Management"
            (Find (Invoke-Check { Test-StabilityTraces }) 'Debugging modes*').Status | Should -Be 'SKIP'
            Set-DosRegValue $c 'SystemStartOptions' 'String' ' NOEXECUTE=OPTIN  NODEBUG  NOVGA'; Set-DosRegValue $mm 'VerifyDrivers' 'String' ''
            (Find (Invoke-Check { Test-StabilityTraces }) 'Debugging modes*').Status | Should -Be 'PASS'
            Set-DosRegValue $c 'SystemStartOptions' 'String' ' TESTSIGNING  DISABLE_INTEGRITY_CHECKS  NOEXECUTE=OPTIN  SAFEBOOT:MINIMAL  DEBUG=NET'; Set-DosRegValue $mm 'VerifyDrivers' 'String' 'nvlddmkm.sys'
            $x = Find (Invoke-Check { Test-StabilityTraces }) 'Debugging modes*'; $x.Status | Should -Be 'WARN'
            $x.Actual | Should -Be 'Driver Verifier (nvlddmkm.sys), safe mode, test signing, driver signature checks off, kernel debugging'
            foreach ($w in 'verifier /reset', 'testsigning off', 'nointegritychecks off', 'debug off', 'safeboot') { $x.Advice | Should -Match ([regex]::Escape($w)) }
        }
        It 'WHEA: corrected processor errors = WARN with the processor number, fatal = FAIL, none = PASS, log not readable = said' {
            $now = Get-Date
            (Find (Invoke-Check { Test-Hardware }) 'Hardware errors (WHEA, 7 days)').Status | Should -Be 'PASS'
            $global:DosEvents = @((New-Event 19 'Microsoft-Windows-WHEA-Logger' $now @{ ApicId = 6; MCABank = 0 }), (New-Event 19 'Microsoft-Windows-WHEA-Logger' $now @{ ApicId = 6 }), (New-Event 18 'Microsoft-Windows-WHEA-Logger' $now @{ ApicId = 2 }))
            $r = Invoke-Check { Test-Hardware }
            $w = Find $r 'Hardware errors: CPU*'; $w.Status | Should -Be 'WARN'; $w.Actual | Should -Match 'APIC ID\) 6 \(2 x\)'
            (Find $r 'Fatal hardware errors*').Status | Should -Be 'FAIL'
            $global:DosEventError = 'Access is denied'
            $x = Find (Invoke-Check { Test-Hardware }) 'Hardware errors (WHEA)'
            $x.Status | Should -Be 'WARN'; $x.Actual | Should -Match 'cannot be read: Access is denied'
        }
        It 'graphics driver: 153 of the NVIDIA driver counts, 153 of a disk does not' {
            $global:DosEvents = @((New-Event 153 'disk' (Get-Date)))
            (Find (Invoke-Check { Test-Hardware }) 'Graphics driver errors*').Status | Should -Be 'PASS'
            $global:DosEvents = @((New-Event 153 'nvlddmkm' (Get-Date)), (New-Event 4101 'Display' (Get-Date)))
            $x = Find (Invoke-Check { Test-Hardware }) 'Graphics driver errors*'; $x.Status | Should -Be 'WARN'; $x.Actual | Should -Match '^1 x Windows reset the graphics driver \(Display 4101\)'
        }
        It 'graphics driver: <Id> "<Text>" = <Status>, <What>' -TestCases @(
            @{ Id = 111; Text = ''; Status = 'WARN'; What = 'extra power is missing' }
            @{ Id = 14; Text = 'GPU has fallen off the bus.'; Status = 'WARN'; What = 'lost contact with the card' }
            @{ Id = 14; Text = 'EDC 3 error'; Status = 'WARN'; What = 'video memory problem' }
            @{ Id = 14; Text = '0000a020 00000000 00000000 00000000 00000000 00000000 00000000 00000000'; Status = 'WARN'; What = 'internal controller stopped' }
            @{ Id = 14; Text = 'CTX SWITCH TIMEOUT, Info 0x1'; Status = 'WARN'; What = 'did not switch tasks' }
            @{ Id = 14; Text = 'CMDre 00000000 00000080'; Status = 'INFO'; What = 'display output error' }
            @{ Id = 109; Text = ''; Status = 'WARN'; What = 'heat or a sensor' }
            @{ Id = 153; Text = 'Resetting TDR occurred on GPUID:100'; Status = 'WARN'; What = 'Windows reset the whole card' }
            @{ Id = 153; Text = 'GpuRcReset TDR occurred on GPUID:100'; Status = 'WARN'; What = 'the driver reset the card' }
            @{ Id = 13; Text = 'Graphics Exception: ESR 0x404490=0x80000001'; Status = 'INFO'; What = 'could not finish work' }
            @{ Id = 14; Text = 'something new'; Status = 'INFO'; What = 'without a readable cause' }
        ) {
            param($Id, $Text, $Status, $What)
            $global:DosEvents = @((New-Event $Id 'nvlddmkm' (Get-Date) @{ d = $Text }))
            $x = Find (Invoke-Check { Test-Hardware }) 'Graphics driver errors*'
            $x.Status | Should -Be $Status; $x.Actual | Should -Match $What; if ($Text) { $x.Actual | Should -Match ([regex]::Escape("Text: $Text")) }
            if ($Status -eq 'INFO') {
                $global:DosEvents = @((New-Event $Id 'nvlddmkm' (Get-Date) @{ d = $Text }), (New-Event $Id 'nvlddmkm' (Get-Date).AddHours(-2) @{ d = $Text }))
                (Find (Invoke-Check { Test-Hardware }) 'Graphics driver errors*').Status | Should -Be 'WARN' -Because 'a second incident in a week'
            }
        }
        It 'graphics driver: rows of one moment are one incident named by the most telling one; companions alone are nothing' {
            $t = (Get-Date).AddHours(-3)
            $global:DosEvents = @((New-Event 13 'nvlddmkm' $t @{ d = 'Graphics Exception' }), (New-Event 14 'nvlddmkm' $t.AddSeconds(5) @{ d = 'GPU has fallen off the bus.' }), (New-Event 153 'nvlddmkm' $t.AddSeconds(20) @{ d = 'Resetting TDR occurred on GPUID:100' }), (New-Event 4101 'Display' $t.AddSeconds(40)))
            $x = Find (Invoke-Check { Test-Hardware }) 'Graphics driver errors*'
            $x.Actual | Should -Match '^1 x the driver lost contact with the card \(nvlddmkm 14\), last'; $x.Advice | Should -Match 'reseat'
            $global:DosEvents = @((New-Event 13 'nvlddmkm' $t @{ d = 'Graphics Exception' }), (New-Event 153 'nvlddmkm' $t.AddSeconds(5) @{ d = 'Resetting TDR occurred on GPUID:100' }))
            (Find (Invoke-Check { Test-Hardware }) 'Graphics driver errors*').Status | Should -Be 'WARN' -Because 'the card was reset'
            $global:DosEvents = @((New-Event 153 'nvlddmkm' $t @{ d = 'Error occurred on GPUID: 100' }))
            (Find (Invoke-Check { Test-Hardware }) 'Graphics driver errors*').Status | Should -Be 'PASS'
        }
        It 'live dumps: the code in the header tells a hang from a report; a dump and its copy count once' {
            $saved = $env:SystemRoot
            $dump = { param($path, $code, $p1) $b = New-Object byte[] 4096; [Text.Encoding]::ASCII.GetBytes('PAGEDU64').CopyTo($b, 0); [BitConverter]::GetBytes([uint32]$code).CopyTo($b, 0x38); [BitConverter]::GetBytes([uint64]$p1).CopyTo($b, 0x40); [IO.File]::WriteAllBytes($path, $b) }
            try {
                $env:SystemRoot = Join-Path $script:sb.Data 'Win'
                $d = Join-Path $env:SystemRoot 'LiveKernelReports'; New-Item -ItemType Directory -Force -Path (Join-Path $d 'WATCHDOG') | Out-Null
                & $dump (Join-Path $d 'WATCHDOG/WATCHDOG-20261215-1103.dmp') 0x1A8 10
                & $dump (Join-Path $d 'WATCHDOG/WATCHDOG-20261215-1104.dmp') 0x1A8 1
                $r = Invoke-Check { Test-StabilityTraces }
                (Find $r 'Hangs without*').Status | Should -Be 'PASS'
                $x = Find $r 'Graphics reports*'; $x.Status | Should -Be 'INFO'; $x.Actual | Should -Match '1 x a monitor was connected but got no picture \(0x1A8\)'; $x.Actual | Should -Match '1 x graphics report asked for with a key'
                & $dump (Join-Path $d 'WATCHDOG-20261212-0521.dmp') 0x141 1; & $dump (Join-Path $d 'WATCHDOG/WATCHDOG-20261212-0521.dmp') 0x141 1; & $dump (Join-Path $d 'WATCHDOG/WATCHDOG-20261212-0524.dmp') 0x117 1
                $x = Find (Invoke-Check { Test-StabilityTraces }) 'Hangs without*'; $x.Status | Should -Be 'WARN'
                $x.Actual | Should -Match '1 x graphics card, one part hung and was reset \(0x141\)'; $x.Actual | Should -Match '1 x graphics card, reset as a whole \(0x117\)'; $x.Actual | Should -Not -Match '1A8'
            } finally { $env:SystemRoot = $saved }
        }
        It 'USB and Bluetooth: gone and back three times = WARN with the name, unplugged by hand = nothing, once = INFO, no log = said' {
            $t = (Get-Date).AddDays(-1); $i = 'USB\VID_046D&PID_C547\5&1&0&2'; $pnp = 'Microsoft-Windows-Kernel-PnP'
            (Find (Invoke-Check { Test-UsbDropouts }) 'USB and*').Status | Should -Be 'PASS'
            Set-DosRegValue "HKLM\SYSTEM\CurrentControlSet\Enum\$i" 'DeviceDesc' 'String' '@usb.inf,%x%;USB Composite Device'
            $gone = @(1..3 | ForEach-Object { New-Event 1010 $pnp $t.AddMinutes($_) @{ DeviceInstanceId = $i } })
            $global:DosEvents = $gone
            (Find (Invoke-Check { Test-UsbDropouts }) 'USB and*').Status | Should -Be 'PASS'
            $global:DosEvents = $gone + @(1..3 | ForEach-Object { New-Event 410 $pnp $t.AddMinutes($_).AddSeconds(4) @{ DeviceInstanceId = $i } })
            $x = Find (Invoke-Check { Test-UsbDropouts }) 'USB and*'; $x.Status | Should -Be 'WARN'; $x.Actual | Should -Match '^3 x gone and back within 10 s: USB Composite Device \(USB\\VID_046D&PID_C547\)'
            $global:DosEvents = @((New-Event 411 $pnp $t @{ DeviceInstanceId = $i; Problem = '0xA' }), (New-Event 411 $pnp $t @{ DeviceInstanceId = $i; Problem = '0x16' }), (New-Event 3 'BTHUSB' $t), (New-Event 2 'HidBth' $t), (New-Event 7 'disk' $t))
            $x = Find (Invoke-Check { Test-UsbDropouts }) 'USB and*'; $x.Status | Should -Be 'INFO'; $x.Actual | Should -Match '1 x could not start'; $x.Actual | Should -Match 'BTHUSB 3'; $x.Actual | Should -Not -Match 'gamepad'
            $day = (Get-Date).Date.AddDays(-2)
            $global:DosEvents = @(1..3 | ForEach-Object { New-Event 2 'HidBth' $day.AddHours($_) })
            (Find (Invoke-Check { Test-UsbDropouts }) 'USB and*').Status | Should -Be 'WARN'
            $global:DosEvents = @(1..3 | ForEach-Object { New-Event 50 'Microsoft-Windows-USB-USBXHCI' $t })
            (Find (Invoke-Check { Test-UsbDropouts }) 'USB and*').Actual | Should -Match 'USB controller \(USBXHCI 50\)'
            $global:DosEventError = 'There is no such log'
            $x = Find (Invoke-Check { Test-UsbDropouts }) 'USB and*'; $x.Status | Should -Be 'WARN'; $x.Actual | Should -Match 'cannot be read: Kernel-PnP/Device Management, Kernel-PnP/Configuration, USB-USBXHCI-Operational, System'
        }
        It 'unexpected shutdowns: 41 and 6008 are one; what the PC was doing is said' {
            $t = (Get-Date).AddHours(-5); $kp = 'Microsoft-Windows-Kernel-Power'
            $global:DosEvents = @((New-Event 41 $kp $t @{ BugcheckCode = 0 }), (New-Event 6008 'EventLog' $t.AddSeconds(20)))
            (Find (Invoke-Check { Test-WindowsHealth }) 'Unexpected shutdowns*').Actual | Should -Match '^1: .* while running'
            foreach ($c in @(@{ SleepInProgress = 4 }, 'while asleep'), @(@{ SleepInProgress = 6 }, 'Fast Startup'), @(@{ SleepInProgress = 5 }, 'hibernation'), @(@{ LongPowerButtonPressDetected = 'true' }, 'power button held'), @(@{ BootAppStatus = '0xC0000411' }, 'Fast Startup failed'), @(@{ ConnectedStandbyInProgress = 'true' }, 'Modern Standby')) {
                $global:DosEvents = @((New-Event 41 $kp $t $c[0]))
                (Find (Invoke-Check { Test-WindowsHealth }) 'Unexpected shutdowns*').Actual | Should -Match $c[1]
            }
            $global:DosEvents = @((New-Event 41 $kp $t), (New-Event 142 $kp $t.AddSeconds(3)))
            (Find (Invoke-Check { Test-WindowsHealth }) 'Unexpected shutdowns*').Actual | Should -Match 'hardware watchdog'
            $global:DosEvents = @((New-Event 6008 'EventLog' $t))
            (Find (Invoke-Check { Test-WindowsHealth }) 'Unexpected shutdowns*').Actual | Should -Match 'no details'
        }
        It 'last start: Fast Startup since the install = WARN, a full start since = INFO, a log that starts later = INFO; failed Fast Startups are named' {
            $kb = 'Microsoft-Windows-Kernel-Boot'; $now = Get-Date
            $script:when = $now.AddDays(-2).ToString('yyyy-MM-dd HH:mm:ss')
            $run = { Find (Invoke-Check { $history.When = $script:when; Test-WindowsHealth }) 'Last start of Windows' }
            $global:DosEvents = @((New-Event 27 $kb $now.AddDays(-3) @{ BootType = 0 }), (New-Event 27 $kb $now.AddDays(-1) @{ BootType = 1 }))
            $x = & $run; $x.Status | Should -Be 'WARN'; $x.Advice | Should -Match 'Restart once'
            (Find (Invoke-Check { $history.When = $script:when; Test-WindowsHealth }) 'Sleep, Fast*').Status | Should -Be 'PASS' -Because 'Fast Startup itself is no fault'
            $global:DosEvents = @((New-Event 27 $kb $now.AddDays(-3) @{ BootType = 0 }), (New-Event 27 $kb $now.AddDays(-1.5) @{ BootType = 0 }), (New-Event 27 $kb $now.AddDays(-1) @{ BootType = 1 }))
            $x = & $run; $x.Status | Should -Be 'INFO'; $x.Actual | Should -Match 'Fast Startup$'
            $global:DosEvents = @((New-Event 27 $kb $now.AddDays(-1) @{ BootType = 1 }))
            (& $run).Status | Should -Be 'INFO'
            $global:DosEvents = @((New-Event 29 $kb $now), (New-Event 27 'Microsoft-Windows-Kernel-General' $now))
            $r = Invoke-Check { Test-WindowsHealth }
            $x = Find $r 'Sleep, Fast*'; $x.Status | Should -Be 'WARN'; $x.Advice | Should -Match 'switch it off'; (Find $r 'Last start of Windows').Count | Should -Be 0
            $global:DosEvents = @((New-Event 137 'Microsoft-Windows-Kernel-Power' $now))
            (Find (Invoke-Check { Test-WindowsHealth }) 'Sleep, Fast*').Status | Should -Be 'INFO'
        }
        It 'memory: below the rating = WARN, at it = PASS, half the number (MHz) = PASS' {
            $m = { param($cur) @([pscustomobject]@{ Capacity = 34359738368; SMBIOSMemoryType = 34; ConfiguredClockSpeed = $cur; Speed = 4800; PartNumber = 'F5-6000J3038F16G' }) }
            $global:DosCim['Win32_Battery'] = @()
            foreach ($c in @(@(4800, 'WARN'), @(6000, 'PASS'), @(3000, 'PASS'), @(6200, 'PASS'))) {
                $global:DosCim['Win32_PhysicalMemory'] = & $m $c[0]
                $r = Invoke-Check { Test-Hardware }
                (Find $r 'Memory speed').Status | Should -Be $c[1] -Because "$($c[0]) MT/s"
            }
        }
        It 'memory channels: one module on a desktop = WARN, on a laptop = INFO; one channel = WARN, two = PASS, unclear names = INFO' {
            $mod = { param($bank, $loc) [pscustomobject]@{ Capacity = 17179869184; SMBIOSMemoryType = 34; ConfiguredClockSpeed = 6000; Speed = 6000; PartNumber = ''; BankLabel = $bank; DeviceLocator = $loc } }
            $global:DosCim['Win32_Battery'] = @()
            $global:DosCim['Win32_PhysicalMemory'] = @(& $mod 'P0 CHANNEL A' 'DIMM 1')
            (Find (Invoke-Check { Test-Hardware }) 'Memory channels').Status | Should -Be 'WARN'
            $global:DosCim['Win32_SystemEnclosure'] = @([pscustomobject]@{ ChassisTypes = @(10) })
            (Find (Invoke-Check { Test-Hardware }) 'Memory channels').Status | Should -Be 'INFO' -Because 'a laptop'
            $global:DosCim.Remove('Win32_SystemEnclosure')
            $global:DosCim['Win32_PhysicalMemory'] = @((& $mod 'P0 CHANNEL A' 'DIMM 1'), (& $mod 'P0 CHANNEL B' 'DIMM 1'))
            $x = Find (Invoke-Check { Test-Hardware }) 'Memory channels'; $x.Status | Should -Be 'PASS'; $x.Actual | Should -Match '^2 channels \(A, B\)'
            $global:DosCim['Win32_PhysicalMemory'] = @((& $mod 'BANK 0' 'DIMM_A1'), (& $mod 'BANK 1' 'DIMM_A2'))
            $x = Find (Invoke-Check { Test-Hardware }) 'Memory channels'; $x.Status | Should -Be 'WARN'; $x.Actual | Should -Match 'all on channel A'
            $global:DosCim['Win32_PhysicalMemory'] = @((& $mod 'BANK 0' 'Controller0-ChannelA-DIMM1'), (& $mod 'BANK 1' 'Controller1-ChannelA-DIMM1'))
            (Find (Invoke-Check { Test-Hardware }) 'Memory channels').Status | Should -Be 'PASS' -Because 'two controllers are two channels'
            $global:DosCim['Win32_PhysicalMemory'] = @((& $mod 'BANK 0' 'DIMM 0'), (& $mod 'BANK 1' 'DIMM 1'))
            (Find (Invoke-Check { Test-Hardware }) 'Memory channels').Status | Should -Be 'INFO'
        }
        It 'monitor: on the built-in graphics with a card = WARN on a desktop, INFO on a laptop; on the card = PASS; no card = SKIP' {
            $vc = { param($name, $ven, $res) [pscustomobject]@{ Name = $name; PNPDeviceID = "PCI\VEN_$ven&DEV_0000\x"; CurrentHorizontalResolution = $res } }
            $global:DosCim['Win32_Battery'] = @()
            $global:DosCim['Win32_VideoController'] = @((& $vc 'AMD Radeon(TM) Graphics' '1002' 1920), (& $vc 'NVIDIA GeForce RTX 5060' '10DE' $null))
            (Find (Invoke-Check { Test-Hardware }) 'Monitor connection').Status | Should -Be 'WARN'
            $global:DosCim['Win32_Battery'] = @([pscustomobject]@{ BatteryStatus = 2 })
            (Find (Invoke-Check { function Get-DomainOSPowerState { @{ OnBattery = $false; Saver = $false } }; Test-Hardware }) 'Monitor connection').Status | Should -Be 'INFO'
            $global:DosCim['Win32_Battery'] = @()
            $global:DosCim['Win32_VideoController'] = @((& $vc 'Intel(R) UHD Graphics 770' '8086' $null), (& $vc 'NVIDIA GeForce RTX 5060' '10DE' 2560))
            (Find (Invoke-Check { Test-Hardware }) 'Monitor connection').Status | Should -Be 'PASS'
            $global:DosCim['Win32_VideoController'] = @((& $vc 'Intel(R) Arc(TM) B580 Graphics' '8086' 2560), (& $vc 'Intel(R) UHD Graphics 770' '8086' $null))
            (Find (Invoke-Check { Test-Hardware }) 'Monitor connection').Status | Should -Be 'PASS' -Because 'an Arc B580 is a card'
            $global:DosCim['Win32_VideoController'] = @((& $vc 'Intel(R) UHD Graphics 770' '8086' 1920))
            (Find (Invoke-Check { Test-Hardware }) 'Monitor connection').Status | Should -Be 'SKIP'
        }
        It 'laptop power: Best power efficiency plugged in or Energy saver = WARN, best performance = PASS, on battery is said, no battery = not checked' {
            $pk = 'HKLM\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes'
            Set-DosRegValue $pk 'ActivePowerScheme' 'String' '381b4222-f694-41f0-9685-ff5bb260df2e'
            Set-DosRegValue $pk 'ActiveOverlayAcPowerScheme' 'String' '961cc777-2547-4f9d-8174-7d86181b8a7a'
            Set-DosRegValue $pk 'ActiveOverlayDcPowerScheme' 'String' '00000000-0000-0000-0000-000000000000'
            $global:DosCim['Win32_Battery'] = @()
            (Find (Invoke-Check { Test-Hardware }) 'Laptop power mode').Count | Should -Be 0
            $global:DosCim['Win32_Battery'] = @([pscustomobject]@{ BatteryStatus = 2 })
            $r = Invoke-Check { function Get-DomainOSPowerState { @{ OnBattery = $false; Saver = $false } }; Test-Hardware }
            (Find $r 'Laptop power mode').Status | Should -Be 'WARN'
            (Find $r 'Power source').Count | Should -Be 0
            Set-DosRegValue $pk 'ActiveOverlayAcPowerScheme' 'String' 'ded574b5-45a0-4f42-8737-46345c09c238'
            $r = Invoke-Check { function Get-DomainOSPowerState { @{ OnBattery = $true; Saver = $false } }; Test-Hardware }
            (Find $r 'Laptop power mode').Status | Should -Be 'PASS'
            (Find $r 'Power source').Status | Should -Be 'INFO'
            (Find (Invoke-Check { function Get-DomainOSPowerState { @{ OnBattery = $false; Saver = $true } }; Test-Hardware }) 'Laptop power mode').Status | Should -Be 'WARN'
            Set-DosRegValue $pk 'ActivePowerScheme' 'String' '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
            Set-DosRegValue $pk 'ActiveOverlayAcPowerScheme' 'String' '961cc777-2547-4f9d-8174-7d86181b8a7a'
            (Find (Invoke-Check { function Get-DomainOSPowerState { @{ OnBattery = $false; Saver = $false } }; Test-Hardware }) 'Laptop power mode').Status | Should -Be 'PASS' -Because 'the power mode applies to Balanced only'
        }
        It 'processor slowdowns: none = PASS, a few = INFO, many reports = WARN; ID 55 does not count' {
            $p = 'Microsoft-Windows-Kernel-Processor-Power'
            $now = Get-Date
            $global:DosEvents = @((New-Event 55 $p $now))
            (Find (Invoke-Check { Test-Hardware }) 'Processor slowdowns*').Status | Should -Be 'PASS'
            $global:DosEvents = @(0..15 | ForEach-Object { New-Event 37 $p $now })
            (Find (Invoke-Check { Test-Hardware }) 'Processor slowdowns*').Status | Should -Be 'INFO' -Because 'one report for 16 processors'
            $global:DosEvents = @(1..5 | ForEach-Object { New-Event 37 $p $now.AddHours(-$_) })
            $x = Find (Invoke-Check { Test-Hardware }) 'Processor slowdowns*'; $x.Status | Should -Be 'WARN'; $x.Actual | Should -Match '^5 reports'
        }
        It 'blue screens: Kernel-Power 41 with a stop code counts (error reporting is off), 0 is a lost power, one crash is counted once' {
            $t = (Get-Date).AddHours(-5)
            $global:DosEvents = @((New-Event 41 'Microsoft-Windows-Kernel-Power' $t @{ BugcheckCode = 292 }), (New-Event 6008 'EventLog' $t.AddSeconds(20)))
            $r = Invoke-Check { Test-WindowsHealth }
            $b = Find $r 'Blue screens (7 days)'; $b.Status | Should -Be 'FAIL'; $b.Actual | Should -Match '0x00000124 \(WHEA_UNCORRECTABLE_ERROR'; $b.Actual | Should -Match '^1:'
            (Find $r 'Unexpected shutdowns*').Count | Should -Be 0
            $global:DosEvents = @((New-Event 41 'Microsoft-Windows-Kernel-Power' $t @{ BugcheckCode = 0 }))
            $r = Invoke-Check { Test-WindowsHealth }
            (Find $r 'Blue screens (7 days)').Count | Should -Be 0
            (Find $r 'Unexpected shutdowns*').Status | Should -Be 'WARN'
            $global:DosEvents = @((New-Event 41 'Microsoft-Windows-Kernel-Power' $t @{ BugcheckCode = 30 }), (New-Event 1001 'Microsoft-Windows-WER-SystemErrorReporting' $t.AddMinutes(1) @{} 'The bugcheck was: 0x0000001e (...)'))
            (Find (Invoke-Check { Test-WindowsHealth }) 'Blue screens (7 days)').Actual | Should -Match '^1:'
        }
    }

    It 'administrator prompt without our option: <v> is shown as "<text>", never a failure' -TestCases @(
        @{ v = 0; text = 'without asking' }, @{ v = 2; text = 'stricter than the Windows default' }, @{ v = 5; text = 'the Windows default' }, @{ v = $null; text = 'the Windows default' }
    ) {
        $k = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
        if ($null -ne $v) { Set-DosRegValue $k 'ConsentPromptBehaviorAdmin' 'DWord' $v }
        Set-DosRegValue $k 'PromptOnSecureDesktop' 'DWord' 0
        $x = Find (Invoke-Check { Test-Notes }) 'Administrator prompt (UAC)'
        $x.Status | Should -Be 'INFO'
        $x.Actual | Should -Match $text
        $x.Actual | Should -Match 'PromptOnSecureDesktop = 0'
        $script:options = @('uac-no-prompt')
        (Find (Invoke-Check { Test-Notes }) 'Administrator prompt (UAC)').Count | Should -Be 0 -Because 'the expected value is compared then'
    }

    It 'web search: shows the policy and the Windows switch, judges neither, and says it is not tested' {
        Set-DosRegValue 'HKCU\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 'DWord' 1
        $x = Find (Invoke-Check { Test-Notes }) 'Web results in Start search'
        $x.Status | Should -Be 'INFO'
        $x.Actual | Should -Match 'DisableSearchBoxSuggestions = 1 .*IsWebSuggestionsEnabled = not set .*Not tested yet'
        Set-DosRegValue 'HKCU\Software\Microsoft\Windows\CurrentVersion\SearchSettings' 'IsWebSuggestionsEnabled' 'DWord' 0
        (Find (Invoke-Check { Test-Notes }) 'Web results in Start search').Actual | Should -Match 'IsWebSuggestionsEnabled = 0'
    }

    It 'SysMain that does not run: the reason is named (FileInfo off, start type, or something stops it)' {
        function script:Use-SysMain($Status, $Type, $Needs) {
            $script:fakeSvc = [pscustomobject]@{ Name = 'SysMain'; Status = $Status; StartType = $Type; ServicesDependedOn = @($Needs) }
            return Find (Invoke-Check { function Get-Service { [CmdletBinding()] param([string]$Name) if ($Name -eq 'SysMain') { $script:fakeSvc } }; Test-TweakLeftovers }) 'SysMain service'
        }
        $ok = [pscustomobject]@{ Name = 'FileInfo'; Status = 'Running'; StartType = 'Boot' }; $off = [pscustomobject]@{ Name = 'FileInfo'; Status = 'Stopped'; StartType = 'Disabled' }
        (Use-SysMain 'Running' 'Automatic' $ok).Status | Should -Be 'PASS'
        $x = Use-SysMain 'Stopped' 'Automatic' $off
        $x.Status | Should -Be 'WARN'; $x.Actual | Should -Match 'FileInfo \(Disabled, Stopped\)'; $x.Advice | Should -Match 'sc\.exe config FileInfo start= boot'
        $x = Use-SysMain 'Stopped' 'Automatic' $ok
        $x.Status | Should -Be 'WARN'; $x.Advice | Should -Match 'restart the PC' ; $x.Advice | Should -Not -Match 'FileInfo'
        (Use-SysMain 'Stopped' 'Disabled' $ok).Advice | Should -Match 'Startup type Automatic'
    }
}
