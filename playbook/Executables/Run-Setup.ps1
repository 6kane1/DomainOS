<#
  Domain OS Setup: runs the playbook (setup-plan.json, written at build time by tools/gen-setup.py from main.yml and
  its task files) without AME Wizard, with AME Wizard's semantics, so the result is the same and Check Domain OS
  verifies it the same way (owner 2026-12-09: our own installer, an options page, Check Domain OS after it).

  Started by DomainOS-Setup.exe as the signed-in user, elevated (AME's "currentUserElevated"):
    powershell -ExecutionPolicy Bypass -File Run-Setup.ps1 -Options "a,b,c" [-WhatIf]

  AME semantics kept (from AME's engine, trusted-uninstaller-cli 0.8.4):
    registryValue  add (default) or delete; HKCU = every user profile (loaded ones, the others loaded from their
                   NTUSER.DAT for the moment, and the Default profile new accounts are made from); REG_DWORD as an
                   unsigned 32-bit number; a refused HKLM write is done again as TrustedInstaller (reg.exe).
    registryKey    delete (AME's default) or add; delete takes the whole subtree; a missing key is no error.
    service        change = the start type (the service manager first, then the Start value under Services\<name>; only
                   when the service exists); stop.
    scheduledTask  disable / enable / delete; a missing task is no error.
    appx           remove (default) every package whose family or name matches, for every user, and its provisioned
                   copy (new accounts do not get it back).
    run            runas currentUserElevated: here, as this process; the default: as TrustedInstaller, like AME (through
                   DomainOS-Setup.exe --ti, given as -Helper; without it as SYSTEM through a one-shot scheduled task);
                   exeDir: started from the Executables folder; wait (default true); handleExitCodes ('!0', '0', '>=1',
                   '<0' ...) -> Halt stops the install whatever errorAction says (AME does the same), Log / Error.
    option / builds  'name' only when that option is ticked, '!name' only when it is not; builds = Windows builds.
    errorAction    Halt stops the install (nothing after it runs); Log and Notify log it and go on; Ignore goes on.
  Progress and the result go to %ProgramData%\Domain OS\Setup\progress.json for the window; every step to
  %ProgramData%\Domain OS\Logs\setup.log. Exit code: 0 done, 1 halted (the log and progress.json say why).
#>
param(
    [string]$Options = '',
    [string]$Plan = '',
    [string]$Helper = '',
    [string]$UserSid = '',
    [switch]$WhatIf
)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $Plan) { $Plan = Join-Path $here 'setup-plan.json' }
$data = if ($env:ProgramData) { Join-Path $env:ProgramData 'Domain OS' } else { Join-Path $here '_data' }
$logDir = Join-Path $data 'Logs'; $setupDir = Join-Path $data 'Setup'
New-Item -ItemType Directory -Force -Path $logDir, $setupDir | Out-Null
$log = Join-Path $logDir 'setup.log'; $progressFile = Join-Path $setupDir 'progress.json'
$chosen = @($Options -split '[,; ]+' | Where-Object { $_ })

function Write-Log([string]$text) {
    $line = '{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $text
    try { Add-Content -Path $log -Value $line -Encoding UTF8 } catch { }
    Write-Host $line
}
$script:progress = [ordered]@{ state = 'running'; status = ''; done = 0; total = 1; step = 0; steps = 0; error = ''; warnings = 0 }
function Save-Progress {
    try {
        $tmp = "$progressFile.tmp"
        [IO.File]::WriteAllText($tmp, ($script:progress | ConvertTo-Json -Compress), (New-Object Text.UTF8Encoding $false))
        Move-Item -Force -LiteralPath $tmp -Destination $progressFile
    } catch { }
}

# ---- conditions ----------------------------------------------------------------------------------------------------
$build = ''
try { $build = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -Name CurrentBuild -ErrorAction Stop).CurrentBuild } catch { }
function Test-Applies($a) {
    $opt = [string]$a.option
    if ($opt) {
        if ($opt.StartsWith('!')) { if ($chosen -contains $opt.Substring(1)) { return $false } }
        elseif (-not ($chosen -contains $opt)) { return $false }
    }
    if ($a.options) { if (-not (@($a.options) | Where-Object { $o = [string]$_; if ($o.StartsWith('!')) { -not ($chosen -contains $o.Substring(1)) } else { $chosen -contains $o } })) { return $false } }
    if ($a.builds -and $build) { if (-not (@($a.builds) | Where-Object { [string]$_ -eq $build })) { return $false } }
    return $true
}
$weights = @{ registryValue = 1; registryKey = 1; service = 4; scheduledTask = 1; appx = 30; run = 5; writeStatus = 0 }
function Get-Weight($a) { if ($a.weight) { return [int]$a.weight } return [int]$weights[[string]$a.kind] }

# ---- running as TrustedInstaller (AME's default "runas"): DomainOS-Setup.exe --ti takes the token of the
# TrustedInstaller service, as AME does; some keys (WindowsRuntime\ActivatableClassId, a few autologgers) refuse SYSTEM.
# Without the helper: SYSTEM through a one-shot scheduled task. --------------------------------------------------------
function Invoke-AsSystem([string]$exe, [string]$arguments, [string]$dir, [int]$timeoutS = 1800) {
    if ($WhatIf) { Write-Log "  (WhatIf) as TrustedInstaller: $exe $arguments"; return 0 }
    if ($Helper -and (Test-Path -LiteralPath $Helper)) {
        $line = '--ti "{0}" -- "{1}" {2}' -f $dir, $exe, $arguments
        $p = Start-Process -FilePath $Helper -ArgumentList $line -Wait -PassThru -WindowStyle Hidden
        if ($p.ExitCode -eq -2147483647) { throw 'TrustedInstaller could not be started' }
        return [int]$p.ExitCode
    }
    $name = 'DomainOS-Setup-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
    $act = if ($dir) { New-ScheduledTaskAction -Execute $exe -Argument $arguments -WorkingDirectory $dir } else { New-ScheduledTaskAction -Execute $exe -Argument $arguments }
    $set = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Seconds $timeoutS)
    Register-ScheduledTask -TaskName $name -Action $act -Settings $set -User 'NT AUTHORITY\SYSTEM' -RunLevel Highest -Force | Out-Null
    try {
        Start-ScheduledTask -TaskName $name
        $t0 = Get-Date
        do {
            Start-Sleep -Milliseconds 400
            $t = Get-ScheduledTask -TaskName $name
            $info = Get-ScheduledTaskInfo -TaskName $name
        } while (($t.State -eq 'Running' -or $info.LastTaskResult -eq 267011) -and ((Get-Date) - $t0).TotalSeconds -lt $timeoutS + 30)
        if ($t.State -eq 'Running') { Stop-ScheduledTask -TaskName $name; throw "timed out after $timeoutS s" }
        return [int]$info.LastTaskResult
    } finally { Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue }
}

# ---- registry ------------------------------------------------------------------------------------------------------
$script:loaded = @()
# A person's account: a local, Microsoft or domain account (S-1-5-21-...) or a work account (Entra ID, S-1-12-1-...).
$userSidRx = '^S-1-(5-21|12-1)-[\d-]+$'
# reg.exe through cmd: with $ErrorActionPreference = 'Stop' Windows PowerShell turns its first line on stderr (a profile in
# use) into an error that ends the caller, 2>$null included.
function Invoke-RegExe([string]$line) { & cmd.exe /c "reg.exe $line >nul 2>&1"; return $LASTEXITCODE }
function Get-UserRoots {
    # (logged once: where the HKCU values go)
    # every real user profile: the loaded hives, the others loaded from NTUSER.DAT, and the Default profile
    $roots = @()
    if ($WhatIf) { return @('HKEY_USERS\S-1-5-21-WHATIF-1001', 'HKEY_USERS\DOS_Default') }
    foreach ($n in [Microsoft.Win32.Registry]::Users.GetSubKeyNames()) {
        if ($n -match $userSidRx) { $roots += "HKEY_USERS\$n" }
    }
    # The account that started Setup must be there (its hive is loaded while it is signed in).
    if ($UserSid -and -not ($roots -contains "HKEY_USERS\$UserSid")) { throw "the registry of the signed-in account ($UserSid) is not loaded" }
    if (-not $WhatIf) {
        foreach ($p in Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList' -ErrorAction SilentlyContinue) {
            $sid = $p.PSChildName
            if ($sid -notmatch $userSidRx -or ($roots -contains "HKEY_USERS\$sid")) { continue }
            $dat = Join-Path ([Environment]::ExpandEnvironmentVariables((Get-ItemProperty $p.PSPath).ProfileImagePath)) 'NTUSER.DAT'
            if (Test-Path -LiteralPath $dat) {
                if ((Invoke-RegExe "load `"HKU\DOS_$sid`" `"$dat`"") -eq 0) { $script:loaded += "HKU\DOS_$sid"; $roots += "HKEY_USERS\DOS_$sid" }
            }
        }
        $def = Join-Path $env:SystemDrive 'Users\Default\NTUSER.DAT'
        if (Test-Path -LiteralPath $def) {
            if ((Invoke-RegExe "load `"HKU\DOS_Default`" `"$def`"") -eq 0) { $script:loaded += 'HKU\DOS_Default'; $roots += 'HKEY_USERS\DOS_Default' }
        }
    }
    return $roots
}
function Unload-Hives {
    [GC]::Collect(); [GC]::WaitForPendingFinalizers()
    foreach ($h in $script:loaded) { [void](Invoke-RegExe "unload `"$h`"") }
    $script:loaded = @()
}
function Get-Roots {
    if (-not $script:userRoots) {
        $script:userRoots = @(Get-UserRoots)
        Write-Log "  HKCU values go to: $($script:userRoots -join ', ')"
        if ($script:userRoots.Count -eq 0) { throw 'no user registry found for the HKCU values' }
    }
    return $script:userRoots
}
# Returns the full paths one by one. (Not "return , @(...)": a foreach over the call would then get ONE item, the
# array, and "$item" joins every user root with a space into one bogus key path - the bug of the first VMware run.)
function Expand-Paths([string]$path) {
    $hive, $sub = $path -split '\\', 2
    switch ($hive.ToUpper()) {
        'HKLM' { return "HKEY_LOCAL_MACHINE\$sub" }
        'HKEY_LOCAL_MACHINE' { return "HKEY_LOCAL_MACHINE\$sub" }
        'HKCU' { $out = @(); foreach ($r in Get-Roots) { $out += "$r\$sub" }; return $out }
        'HKEY_CURRENT_USER' { $out = @(); foreach ($r in Get-Roots) { $out += "$r\$sub" }; return $out }
        default { throw "unknown hive $hive" }
    }
}
function Open-Base([string]$full) {
    $hive, $sub = $full -split '\\', 2
    $base = if ($hive -eq 'HKEY_LOCAL_MACHINE') { [Microsoft.Win32.Registry]::LocalMachine } else { [Microsoft.Win32.Registry]::Users }
    if ($hive -eq 'HKEY_USERS') { $user, $sub = $sub -split '\\', 2; return @($base, "$user\$sub") }
    return @($base, $sub)
}
function Set-RegValue([string]$full, [string]$name, [string]$type, $data) {
    if ($WhatIf) { Write-Log "  (WhatIf) set $full [$name] $type = $data"; return }
    $base, $sub = Open-Base $full
    $kind = switch ($type.ToUpper()) { 'REG_DWORD' { 'DWord' } 'REG_QWORD' { 'QWord' } 'REG_SZ' { 'String' } 'REG_EXPAND_SZ' { 'ExpandString' } 'REG_MULTI_SZ' { 'MultiString' } 'REG_BINARY' { 'Binary' } default { throw "unknown type $type" } }
    $v = switch ($kind) {
        'DWord' { [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32][string]$data), 0) }
        'QWord' { [BitConverter]::ToInt64([BitConverter]::GetBytes([uint64][string]$data), 0) }
        'MultiString' { [string[]](([string]$data) -split '\\0') }
        'Binary' { $s = [string]$data; [byte[]](0..($s.Length / 2 - 1) | ForEach-Object { [Convert]::ToByte($s.Substring($_ * 2, 2), 16) }) }
        default { [string]$data }
    }
    try {
        $k = $base.CreateSubKey($sub)
        try { $k.SetValue($name, $v, [Microsoft.Win32.RegistryValueKind]$kind) } finally { $k.Close() }
    } catch {
        # PowerShell wraps .NET errors (MethodInvocationException): the cause is the innermost exception.
        $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }
        $denied = $e -is [System.UnauthorizedAccessException] -or $e -is [System.Security.SecurityException]
        if (-not $denied -or -not $full.StartsWith('HKEY_LOCAL_MACHINE')) { throw }
        Write-Log "  $full [$name]: refused for administrators, written as TrustedInstaller"
        $regType = $type.ToUpper(); $regData = [string]$data
        $code = Invoke-AsSystem (Join-Path $env:SystemRoot 'System32\reg.exe') ('add "HKLM\{0}" /v "{1}" /t {2} /d "{3}" /f' -f $full.Substring(19), $name, $regType, $regData) ''
        if ($code -ne 0) { throw "access denied, and as SYSTEM reg.exe ended with $code" }
    }
}
function Remove-RegValue([string]$full, [string]$name) {
    if ($WhatIf) { Write-Log "  (WhatIf) delete $full [$name]"; return }
    $base, $sub = Open-Base $full
    $k = $base.OpenSubKey($sub, $true)
    if ($k) { try { $k.DeleteValue($name, $false) } finally { $k.Close() } }
}
function Set-RegKey([string]$full, [string]$op) {
    if ($WhatIf) { Write-Log "  (WhatIf) key $op $full"; return }
    $base, $sub = Open-Base $full
    if ($op -eq 'add') { $base.CreateSubKey($sub).Close() } else { $base.DeleteSubKeyTree($sub, $false) }
}

# ---- one action ----------------------------------------------------------------------------------------------------
function Invoke-Action($a) {
    switch ([string]$a.kind) {
        'writeStatus' { $script:progress.status = [string]$a.status; Write-Log "== $($a.status)" }
        'registryValue' {
            $op = if ($a.operation) { [string]$a.operation } else { 'add' }
            foreach ($full in Expand-Paths ([string]$a.path)) {
                if ($op -eq 'delete') { Remove-RegValue $full ([string]$a.value) } else { Set-RegValue $full ([string]$a.value) ([string]$a.type) $a.data }
            }
        }
        'registryKey' {
            $op = if ($a.operation) { [string]$a.operation } else { 'delete' }
            foreach ($full in Expand-Paths ([string]$a.path)) { Set-RegKey $full $op }
        }
        'service' {
            $name = [string]$a.name; $op = if ($a.operation) { [string]$a.operation } else { 'delete' }
            $key = "HKLM:\SYSTEM\CurrentControlSet\Services\$name"
            if (-not (Test-Path $key)) { Write-Log "  service $name is not on this PC: skipped"; return }
            switch ($op) {
                'change' {
                    # Through the service manager first: it keeps its own copy of the start type and reads the registry only at
                    # boot, so with the registry alone a trigger could still start the service until the restart.
                    # Set-Service, not sc.exe: sc.exe also clears the "delayed start" flag, which Undo does not know about.
                    $word = @{ '2' = 'Automatic'; '3' = 'Manual'; '4' = 'Disabled' }[[string]$a.startup]
                    if ($word -and -not $WhatIf) { try { Set-Service -Name $name -StartupType $word -ErrorAction Stop } catch { } }
                    if ($WhatIf -or [string](Get-ItemProperty -LiteralPath $key).Start -ne [string]$a.startup) { Set-RegValue "HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\$name" 'Start' 'REG_DWORD' ([string]$a.startup) }
                    # Automatic says only what happens at the next start of Windows: SysMain, switched off by another tweak, would stand still until then.
                    if ([string]$a.startup -eq '2' -and -not $WhatIf -and [string](Get-Service -Name $name -ErrorAction SilentlyContinue).Status -ne 'Running') {
                        try { Start-Service -Name $name -ErrorAction Stop; Write-Log "  service $name was not running: started" }
                        catch { Write-Log "  service $name does not start now ($($_.Exception.Message)): Windows tries again at the restart, Check says why if it does not run" }
                    }
                }
                'stop' { if ($WhatIf) { Write-Log "  (WhatIf) stop $name" } else { Stop-Service -Name $name -Force -ErrorAction Stop } }
                'start' { if ($WhatIf) { Write-Log "  (WhatIf) start $name" } else { Start-Service -Name $name -ErrorAction Stop } }
                default { throw "service operation $op is not used by Domain OS and not supported" }
            }
        }
        'scheduledTask' {
            $p = [string]$a.path; $op = if ($a.operation) { [string]$a.operation } else { 'delete' }
            $i = $p.LastIndexOf('\'); $folder = $p.Substring(0, $i + 1); $tn = $p.Substring($i + 1)
            if ($WhatIf) { Write-Log "  (WhatIf) task $op $p"; return }
            $t = Get-ScheduledTask -TaskPath $folder -TaskName $tn -ErrorAction SilentlyContinue
            if (-not $t) { Write-Log "  task $p is not on this PC: skipped"; return }
            $flag = switch ($op) { 'disable' { '/Disable' } 'enable' { '/Enable' } 'delete' { '' } default { throw "task operation $op is not supported" } }
            try {
                switch ($op) { 'disable' { Disable-ScheduledTask -InputObject $t | Out-Null } 'enable' { Enable-ScheduledTask -InputObject $t | Out-Null } 'delete' { Unregister-ScheduledTask -InputObject $t -Confirm:$false } }
            } catch {
                $sargs = if ($op -eq 'delete') { "/Delete /TN `"$p`" /F" } else { "/Change /TN `"$p`" $flag" }
                $code = Invoke-AsSystem (Join-Path $env:SystemRoot 'System32\schtasks.exe') $sargs ''
                if ($code -ne 0) { throw "refused, and as SYSTEM schtasks ended with $code" }
            }
        }
        'appx' {
            $n = [string]$a.name; $type = if ($a.type) { [string]$a.type } else { 'family' }
            if ($WhatIf) { Write-Log "  (WhatIf) remove apps $type $n"; return }
            # Both lists are read once for all app steps (the provisioned list opens a DISM session every time). What a removal
            # took off is gone from the lists too; the final check reads Windows again.
            if ($null -eq $script:appList) {
                $script:appList = @(Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue)
                $script:provList = @(Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue)
            }
            $pk = @($script:appList | Where-Object { $_.PackageFamilyName -like $n -or $_.Name -like $n -or $_.PackageFullName -like $n })
            foreach ($p in $pk) {
                try { Remove-AppxPackage -Package $p.PackageFullName -AllUsers -ErrorAction Stop } catch { Write-Log "  $($p.PackageFullName): $($_.Exception.Message)" }
            }
            $prov = @($script:provList | Where-Object { $_.DisplayName -like $n -or $_.PackageName -like $n })
            foreach ($p in $prov) { try { Remove-AppxProvisionedPackage -Online -PackageName $p.PackageName -ErrorAction Stop | Out-Null } catch { Write-Log "  provisioned $($p.PackageName): $($_.Exception.Message)" } }
            $script:appList = @($script:appList | Where-Object { $pk -notcontains $_ }); $script:provList = @($script:provList | Where-Object { $prov -notcontains $_ })
            Write-Log "  apps ${n}: $($pk.Count) removed, $($prov.Count) provisioned removed"
        }
        'run' {
            $exe = [Environment]::ExpandEnvironmentVariables([string]$a.exe)
            $arguments = [Environment]::ExpandEnvironmentVariables([string]$a.args)
            $dir = if ([string]$a.exeDir -eq 'true') { $here } else { '' }
            if ($dir -and (Test-Path -LiteralPath (Join-Path $dir $exe))) { $exe = Join-Path $dir $exe }
            $wait = -not ([string]$a.wait -eq 'false')
            $runas = [string]$a.runas
            Write-Log "  run ($(if ($runas) { $runas } elseif ($Helper) { 'TrustedInstaller' } else { 'SYSTEM' })): $exe $arguments"
            if ($runas -eq 'currentUserElevated' -or $runas -eq 'currentUser') {
                if ($WhatIf) { $code = 0 }
                else {
                    $psi = New-Object Diagnostics.ProcessStartInfo $exe, $arguments
                    $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
                    if ($dir) { $psi.WorkingDirectory = $dir }
                    $proc = [Diagnostics.Process]::Start($psi)
                    if (-not $wait) { return }
                    $proc.WaitForExit(); $code = $proc.ExitCode
                }
            } else {
                $code = Invoke-AsSystem $exe $arguments $dir
            }
            $h = $a.handleExitCodes
            if ($h) {
                foreach ($k in $h.PSObject.Properties.Name) {
                    if (Test-ExitCode $k $code) {
                        $what = [string]$h.$k
                        if ($what -eq 'Halt') { throw "HALT: exit code $code$(Get-CheckFails $arguments)" }
                        if ($what -eq 'Error') { throw "exit code $code" }
                        Write-Log "  exit code $code ($what)"; break
                    }
                }
            }
        }
        default { throw "unknown action $($a.kind)" }
    }
}
# The install ends with Check-DomainOS.ps1 -AfterInstall: when it stops the install, the differences it found go into the
# log and the error text, so nobody is left with a bare exit code.
function Get-CheckFails([string]$arguments) {
    if ($arguments -notlike '*Check-DomainOS.ps1*') { return '' }
    $all = @(Get-Content -LiteralPath (Join-Path $env:ProgramData 'Domain OS\Logs\check.log') -Encoding UTF8 -ErrorAction SilentlyContinue)
    $from = 0; for ($i = 0; $i -lt $all.Count; $i++) { if ($all[$i] -like '-----*') { $from = $i } }
    $bad = @($all | Select-Object -Skip $from | Where-Object { $_ -match '^\s*FAIL\s' } | ForEach-Object { $_.Trim() })
    foreach ($b in $bad) { Write-Log "  $b" }
    if ($bad.Count -eq 0) { return '' }
    return '; ' + (@($bad | Select-Object -First 3) -join '; ')
}
function Test-ExitCode([string]$key, [int]$code) {
    $neg = $key.StartsWith('!'); if ($neg) { $key = $key.Substring(1) }
    $hit = if ($key.StartsWith('>=')) { $code -ge [int]$key.Substring(2) } elseif ($key.StartsWith('<=')) { $code -le [int]$key.Substring(2) }
           elseif ($key.StartsWith('>')) { $code -gt [int]$key.Substring(1) } elseif ($key.StartsWith('<')) { $code -lt [int]$key.Substring(1) } else { $code -eq [int]$key }
    if ($neg) { return -not $hit } return $hit
}

# ---- the run -------------------------------------------------------------------------------------------------------
$doc = Get-Content -Raw -Encoding UTF8 -LiteralPath $Plan | ConvertFrom-Json
$acts = @($doc.actions | Where-Object { Test-Applies $_ })
$script:progress.total = [Math]::Max(1, ($acts | ForEach-Object { Get-Weight $_ } | Measure-Object -Sum).Sum)
$script:progress.steps = $acts.Count
Write-Log "Domain OS Setup $($doc.version): $($acts.Count) of $(@($doc.actions).Count) steps for the options [$($chosen -join ', ')] on build $build$(if ($WhatIf) { ' (WhatIf)' })"
Save-Progress
$halted = $false
try {
    $i = 0
    foreach ($a in $acts) {
        $i++; $script:progress.step = $i
        try { Invoke-Action $a }
        catch {
            $ea = if ($a.errorAction) { [string]$a.errorAction } elseif ($a.kind -eq 'scheduledTask' -or ($a.kind -eq 'service' -and ($a.operation -eq 'stop' -or $a.operation -eq 'start'))) { 'Log' } else { 'Notify' }
            $msg = "$($a.src) ($($a.kind)): $($_.Exception.Message)"
            if ($_.Exception.Message.StartsWith('HALT: ')) { $ea = 'Halt' }
            if ($ea -eq 'Halt') { $halted = $true; $script:progress.state = 'halted'; $script:progress.error = $msg; Write-Log "HALT $msg"; break }
            if ($ea -ne 'Ignore') { $script:progress.warnings++; Write-Log "WARN $msg" }
        }
        $script:progress.done += Get-Weight $a
        Save-Progress
    }
} finally { Unload-Hives }
if (-not $halted) { $script:progress.state = 'done'; $script:progress.status = 'Finished'; Write-Log "Done: $($acts.Count) steps, $($script:progress.warnings) warnings" }
Save-Progress
exit $(if ($halted) { 1 } else { 0 })
