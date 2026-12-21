<#
  Run-WindowTest.ps1 - the automatic checks of a Toolbox test build on a real Windows, in a VIRTUAL MACHINE ONLY.
  The last check clicks every control of every tool (Recycle Bin, interrupts, factory reset ...), so the script refuses
  to run on a physical PC. Take a snapshot first and go back to it afterwards.
  Needs: Windows 11 with Domain OS installed, administrator rights, 100 % scaling.
  Usage: powershell -ExecutionPolicy Bypass -File .\Run-WindowTest.ps1
  Result: window-test-result.zip on the desktop.
#>
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$cs = Get-CimInstance Win32_ComputerSystem
if ("$($cs.Manufacturer) $($cs.Model)" -notmatch 'VMware|VirtualBox|Virtual Machine|QEMU|KVM') {
    Write-Host "This is not a virtual machine ($($cs.Manufacturer) $($cs.Model)). Nothing was started." -ForegroundColor Red
    exit 2
}
$me = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { Write-Host 'Start it as administrator.' -ForegroundColor Red; exit 2 }
if ((Read-Host 'Did you take a snapshot of this virtual machine? Type YES') -cne 'YES') { exit 2 }

$out = Join-Path $here 'result'
Remove-Item -LiteralPath $out -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $out | Out-Null
$sum = Join-Path $out 'summary.txt'
$script:bad = 0
function Say([string]$t) { Write-Host $t; Add-Content -LiteralPath $sum -Value $t -Encoding UTF8 }
function Check([string]$name, [bool]$ok, [string]$more = '') { if ($ok) { Say "PASS  $name" } else { $script:bad++; Say "FAIL  $name  $more" } }
$tb = Join-Path $here 'DomainScheduler.exe'; $probe = Join-Path $here 'labprobe.exe'; $lab = Join-Path $here 'lab.exe'
function Probe { $r = & $probe @args 2>$null; return ($r -join "`n") }
function Stop-Tb { Get-Process -Name DomainScheduler -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Seconds 2 }
function Width { $m = [regex]::Match((Probe windows), 'window: DomainOSToolbox \|[^|]*\| (\d+)x'); if ($m.Success) { [int]$m.Groups[1].Value } else { 0 } }
function Start-Tb([string]$arg) {
    if ($arg) { Start-Process -FilePath $tb -ArgumentList $arg } else { Start-Process -FilePath $tb }
    for ($i = 0; $i -lt 40; $i++) { Start-Sleep -Milliseconds 500; if ((Width) -gt 0) { break } }
    Start-Sleep -Seconds 3
}
$v = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
Say "Windows $($v.DisplayVersion) $($v.CurrentBuild).$($v.UBR), Toolbox $((Get-Item -LiteralPath $tb).VersionInfo.ProductVersion), $(Get-Date -Format s)"

# 1. the unit tests as Windows programs
foreach ($t in Get-ChildItem -LiteralPath (Join-Path $here 'unit') -Filter *.exe) {
    $f = Join-Path $out ($t.BaseName + '.txt')
    $p = Start-Process -FilePath $t.FullName -ArgumentList '--test-threads=2' -PassThru -Wait -NoNewWindow -RedirectStandardOutput $f -RedirectStandardError "$f.err"
    $line = (Select-String -LiteralPath $f -Pattern '^test result' | Select-Object -Last 1).Line
    Check "unit tests $($t.BaseName)" ($p.ExitCode -eq 0) "$line"
    if ($line) { Say "      $line" }
}

# 2. start, answer, a shutdown that is cancelled, the end of the session
Stop-Tb; Start-Tb
$w = Width
Check 'Toolbox opens its window on Domain OS' ($w -ge 1100) "width $w (a small window is the lock screen: is Domain OS installed here?)"
Check 'the window answers' ((Probe alive DomainOSToolbox).Trim() -eq 'alive')
$q = (Probe msg DomainOSToolbox 0x11 0 0).Trim(); [void](Probe msg DomainOSToolbox 0x16 0 0); Start-Sleep -Seconds 2
Check 'a cancelled shutdown leaves Toolbox running' ($q -eq 'result 1' -and (Probe alive DomainOSToolbox).Trim() -eq 'alive') "answer '$q'"
$p = Get-Process -Name DomainScheduler -ErrorAction SilentlyContinue | Select-Object -First 1
if ($p) {
    $c0 = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 20; $p.Refresh()
    Say ("      window open: {0:N1} ms CPU per second, {1:N0} MB" -f (($p.TotalProcessorTime.TotalMilliseconds - $c0) / 20), ($p.WorkingSet64 / 1MB))
}
[void](Probe msg DomainOSToolbox 0x16 1 0); Start-Sleep -Seconds 8
Check 'the end of the session closes Toolbox' (-not (Get-Process -Name DomainScheduler -ErrorAction SilentlyContinue))

# 3. start in the tray
Stop-Tb; Start-Process -FilePath $tb -ArgumentList '--autostart'; Start-Sleep -Seconds 15
Check 'a start in the tray opens no window' ((Width) -eq 0)
$p = Get-Process -Name DomainScheduler -ErrorAction SilentlyContinue | Select-Object -First 1
Check 'Toolbox runs in the tray' ($null -ne $p)
if ($p) {
    $c0 = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 30; $p.Refresh()
    Say ("      in the tray: {0:N1} ms CPU per second, {1:N0} MB" -f (($p.TotalProcessorTime.TotalMilliseconds - $c0) / 30), ($p.WorkingSet64 / 1MB))
}
Stop-Tb
Copy-Item -LiteralPath (Join-Path $env:ProgramData 'Domain OS Toolbox\log.txt') -Destination $out -ErrorAction SilentlyContinue

# 4. every tool, every control (last: it really uses them)
Say 'Now every control of every tool is clicked, up to 15 minutes. Do not touch the mouse.'
$state = Join-Path $here 'state'; New-Item -ItemType Directory -Force -Path $state | Out-Null
$env:DOS_SMOKE = '1'; $env:DOS_SHOT_TOOLPAGE = 'gpu'; $env:DOS_SHOT_H = '3600'; $env:DOS_LAB_STATE = $state
$f = Join-Path $out 'smoke.txt'
$p = Start-Process -FilePath $lab -PassThru -NoNewWindow -RedirectStandardOutput $f -RedirectStandardError "$f.err"
[void]$p.Handle   # else ExitCode stays empty
$done = $p.WaitForExit(900000); if (-not $done) { $p.Kill() }
$n = [regex]::Match([string](Get-Content -LiteralPath $f -Raw), 'smoke: ok\D*(\d+)').Groups[1].Value
Check 'every control clicked' ($done -and $p.ExitCode -eq 0 -and $n -and [int]$n -ge 250) "exit $($p.ExitCode), controls '$n'"
if ($n) { Say "      $n controls" }

Say $(if ($script:bad) { "$($script:bad) checks FAILED" } else { 'ALL PASSED' })
$zip = Join-Path ([Environment]::GetFolderPath('Desktop')) 'window-test-result.zip'
Compress-Archive -Path (Join-Path $out '*') -DestinationPath $zip -Force
Write-Host "Saved: $zip. Now go back to the snapshot." -ForegroundColor Cyan
exit $script:bad
