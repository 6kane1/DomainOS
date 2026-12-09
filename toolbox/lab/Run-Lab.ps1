<#
  Run-Lab.ps1 - the Toolbox lab test: the stand-in game (dosgame.exe) with the Toolbox and without it, nobody at the PC.

  Every run: a background program (dosgame.exe --bg, three threads working in bursts) + the game for $Seconds seconds;
  the game counts its own frames (the first $Skip seconds are left out: the Toolbox needs them to take the game).
  The stand-in game is started under the name cs2.exe, so the Toolbox takes it with the factory profile of that game
  (the main thread "MainThrd" goes to Highest; the stand-in has no "GlobPool" or "D3D11RenderThread" thread).
  Variants, interleaved, a different order every round:
    N    the Toolbox is not running
    G    the game threads optimizer
    GS   the game threads optimizer and the system threads optimizer
  After the runs the script checks what must hold (see "Checks" at the end) and exits with 1 when a check fails.
  Output: lab-results.json, lab-summary.md (also appended to the GitHub step summary), per-run json and Toolbox log parts.
  Changes only the Toolbox's own switches and the watchlist of this account.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Toolbox,
    [Parameter(Mandatory)][string]$Game,
    [string]$Out = (Join-Path (Get-Location) 'lab-out'),
    [ValidateRange(1, 12)][int]$Rounds = 3,
    [ValidateRange(15, 300)][int]$Seconds = 40,
    [ValidateRange(5, 200)][int]$Skip = 15
)
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force -Path $Out | Out-Null
# The Toolbox keeps its switches and the watchlist in the account's own key. (HKLM\SOFTWARE\Domain OS\Toolbox holds only the
# GPU overclock and one-shot flags: values written there are never read as switches. The first lab run showed it: every
# "variant" behaved the same.)
$user = 'HKCU:\Software\DomainScheduler'
$key = $user
$logFile = Join-Path $env:ProgramData 'Domain OS Toolbox\log.txt'
$switches = @()
$variants = [ordered]@{
    'N' = $null
    'G' = @{ SysThreadsStrict = 'False' }
    'GS' = @{ SysThreadsStrict = 'True'; SysThreadsConfirmed = 'True' }
}
function Log([string]$t) { Write-Host ("{0:HH:mm:ss}  {1}" -f (Get-Date), $t) }
function Tb([string]$what) { (Start-Process -FilePath $Toolbox -ArgumentList '--auto', $what -PassThru -Wait -WindowStyle Hidden).ExitCode }
function Stop-Tb {
    if (Get-Process -Name DomainScheduler -ErrorAction SilentlyContinue) {
        [void](Tb 'off'); Start-Sleep -Seconds 3
        Get-Process -Name DomainScheduler -ErrorAction SilentlyContinue | ForEach-Object { [void]$_.CloseMainWindow() }
        Start-Sleep -Seconds 2
        Get-Process -Name DomainScheduler -ErrorAction SilentlyContinue | Stop-Process -Force
        Start-Sleep -Seconds 2
    }
}
function Start-Tb {
    Start-Process -FilePath $Toolbox -ArgumentList '--autostart' | Out-Null
    $st = 3
    for ($i = 0; $i -lt 40; $i++) { Start-Sleep -Seconds 1; $st = Tb 'status'; if ($st -ne 3) { break } }
    $on = Tb 'on'
    Log "  Toolbox started (status $st, auto on -> $on)"
}
if (-not (Test-Path -LiteralPath $user)) { New-Item -Path $user -Force | Out-Null }
# The game is a copy of the stand-in named cs2.exe: the Toolbox then applies the factory profile it ships for that name.
$standIn = $Game
$Game = Join-Path (Split-Path -Parent $standIn) 'cs2.exe'
Copy-Item -LiteralPath $standIn -Destination $Game -Force
Set-ItemProperty -LiteralPath $user -Name 'WatchList' -Value 'cs2.exe' -Type String
$bg = Join-Path (Split-Path -Parent $Game) 'dosbg.exe'
Copy-Item -LiteralPath $standIn -Destination $bg -Force
$cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1)
Log ("Machine: {0}, {1} logical processors, {2}" -f $cpu.Name.Trim(), [Environment]::ProcessorCount, (Get-CimInstance Win32_OperatingSystem).Caption)
Log ("Toolbox {0}; {1} rounds x {2} variants x {3} s (first {4} s not counted)" -f (Get-Item -LiteralPath $Toolbox).VersionInfo.ProductVersion, $Rounds, $variants.Count, $Seconds, $Skip)

$rows = New-Object System.Collections.Generic.List[object]
$names = @($variants.Keys)
try {
    for ($r = 1; $r -le $Rounds; $r++) {
        $order = @($names | Sort-Object { ([array]::IndexOf($names, $_) + $r * 3) % $names.Count })   # rotates every round
        foreach ($v in $order) {
            Log "Round $r/$Rounds  $v"
            Stop-Tb
            $mark = if (Test-Path -LiteralPath $logFile) { (Get-Item -LiteralPath $logFile).Length } else { 0 }
            if ($v -ne 'N') {
                foreach ($s in $switches) { Set-ItemProperty -LiteralPath $key -Name $s -Value 'True' -Type String }
                foreach ($s in $variants[$v].Keys) { Set-ItemProperty -LiteralPath $key -Name $s -Value $variants[$v][$s] -Type String }
                Start-Tb
            }
            $b = Start-Process -FilePath $bg -ArgumentList '--bg', ($Seconds + 20) -PassThru -WindowStyle Hidden
            try { $b.PriorityClass = 'Normal' } catch { }   # the runner starts its children below normal: every variant begins from normal
            $json = Join-Path $Out ("r{0}-{1}.json" -f $r, $v)
            $tbCpu0 = (Get-Process -Name DomainScheduler -ErrorAction SilentlyContinue | Measure-Object -Property CPU -Sum).Sum
            $g = Start-Process -FilePath $Game -ArgumentList '--seconds', $Seconds, '--skip', $Skip, '--out', "`"$json`"" -PassThru
            try { $g.PriorityClass = 'Normal' } catch { }
            if (-not $g.WaitForExit(($Seconds + 60) * 1000)) { $g.Kill(); Log '  the game did not end in time' }
            $tbCpu1 = (Get-Process -Name DomainScheduler -ErrorAction SilentlyContinue | Measure-Object -Property CPU -Sum).Sum
            if (-not $b.HasExited) { $b.Kill() }
            if (-not (Test-Path -LiteralPath $json)) { Log '  no result file'; continue }
            $d = Get-Content -LiteralPath $json -Raw | ConvertFrom-Json
            $logPart = ''
            if ($v -ne 'N' -and (Test-Path -LiteralPath $logFile)) {
                Stop-Tb   # the session line is written when the game is given back
                $fs = [IO.File]::Open($logFile, 'Open', 'Read', 'ReadWrite'); [void]$fs.Seek([Math]::Min($mark, $fs.Length), 'Begin')
                $sr = New-Object IO.StreamReader($fs); $logPart = $sr.ReadToEnd(); $sr.Dispose(); $fs.Dispose()
                Set-Content -LiteralPath (Join-Path $Out ("r{0}-{1}.log.txt" -f $r, $v)) -Value $logPart -Encoding UTF8
            }
            $took = [bool]($logPart -match 'Game: cs2\.exe')
            $rows.Add([pscustomobject]@{
                Round = $r; Variant = $v; Fps = $d.fps; Low1 = $d.low1; Low01 = $d.low01; P99 = $d.p99_ms; Max = $d.max_ms; Over2x = $d.over2x; Over4x = $d.over4x
                AudioP99 = $d.audio_late_p99_us; AudioMax = $d.audio_late_max_us; Class = $d.class; MainPrio = $d.main.prio; RenderPrio = $d.render.prio; AudioPrio = $d.audio.prio
                MainCpuChanges = $d.main.cpu_changes; Took = $took; Front = $d.in_front_share
                SysOn = [bool]($logPart -match 'System threads: on \('); SysBack = [bool]($logPart -match 'System threads: off, |Reverted \([A-Za-z]+\): [1-9]'); Bad = [bool]($logPart -cmatch 'could not be put back|ERROR|panicked')
                ToolboxCpuPct = $(if ($null -ne $tbCpu0 -and $null -ne $tbCpu1) { [math]::Round(($tbCpu1 - $tbCpu0) / $Seconds * 100, 2) } else { 0 })
            })
            Log ("  fps {0}  1% low {1}  0.1% low {2}  frames over 2x median {3}  audio late p99 {4} us  class {5}  main prio {6}  taken by Toolbox: {7}" -f $d.fps, $d.low1, $d.low01, $d.over2x, $d.audio_late_p99_us, $d.class, $d.main.prio, $took)
        }
    }
    # The game is closed and started again while another program still holds a handle to the first process (Windows
    # then keeps the ended process in its table): the new one must be taken.
    Log 'The game restarted, a handle to the ended one is held'
    Stop-Tb
    foreach ($kv in @{ SysThreadsStrict = 'False'; SysThreadsMode = 'game' }.GetEnumerator()) { Set-ItemProperty -LiteralPath $key -Name $kv.Key -Value $kv.Value -Type String }
    $mark = if (Test-Path -LiteralPath $logFile) { (Get-Item -LiteralPath $logFile).Length } else { 0 }
    Start-Tb
    $g1 = Start-Process -FilePath $Game -ArgumentList '--seconds', 60, '--skip', 5, '--out', "`"$(Join-Path $Out 're1.json')`"" -PassThru
    $held = $g1.Handle
    Start-Sleep -Seconds 15
    $g1.Kill(); [void]$g1.WaitForExit(5000)
    Start-Sleep -Seconds 8
    $g2 = Start-Process -FilePath $Game -ArgumentList '--seconds', 60, '--skip', 5, '--out', "`"$(Join-Path $Out 're2.json')`"" -PassThru
    Start-Sleep -Seconds 20
    $id1 = $g1.Id; $id2 = $g2.Id
    $g2.Kill(); Start-Sleep -Seconds 4
    Stop-Tb
    $fs = [IO.File]::Open($logFile, 'Open', 'Read', 'ReadWrite'); [void]$fs.Seek([Math]::Min($mark, $fs.Length), 'Begin')
    $sr = New-Object IO.StreamReader($fs); $reLog = $sr.ReadToEnd(); $sr.Dispose(); $fs.Dispose()
    $re1 = $reLog -match "Game: cs2\.exe \(PID $id1\)"; $re2 = $reLog -match "Game: cs2\.exe \(PID $id2\)"
    Log ("  first taken {0}, second taken {1}, handle held {2}" -f $re1, $re2, ($held -ne [IntPtr]::Zero))
    $g1.Dispose()
    # Game mask (CPU Sets) and Process affinity: on which processors the game's threads are really seen. Processor 1 only.
    $maskRows = [ordered]@{}
    foreach ($m in @(@('none', 'False', 'False'), @('mask', 'True', 'False'), @('affinity', 'False', 'True'))) {
        Stop-Tb
        foreach ($kv in @{ GameSetsOn = $m[1]; GameSetsMask = '2'; GameAffOn = $m[2]; GameAffMask = '2' }.GetEnumerator()) { Set-ItemProperty -LiteralPath $key -Name $kv.Key -Value $kv.Value -Type String }
        Start-Tb
        $o = Join-Path $Out "mask-$($m[0]).json"
        $g = Start-Process -FilePath $Game -ArgumentList '--seconds', 35, '--skip', 15, '--out', "`"$o`"" -PassThru
        if (-not $g.WaitForExit(95000)) { $g.Kill() }
        $d = Get-Content -LiteralPath $o -Raw | ConvertFrom-Json
        $all = ($d.on_cpu | Measure-Object -Sum).Sum
        $maskRows[$m[0]] = [math]::Round(100.0 * $d.on_cpu[1] / [math]::Max(1, $all), 1)
        Log ("  {0}: {1}% of the samples on processor 1 ({2})" -f $m[0], $maskRows[$m[0]], ($d.on_cpu -join ' '))
    }
    Stop-Tb
    foreach ($n1 in 'GameSetsOn', 'GameAffOn') { Set-ItemProperty -LiteralPath $key -Name $n1 -Value 'False' -Type String }
    # A game under Easy Anti-Cheat (the stand-in under such a name): untouched until the user allows it.
    Log 'An Easy Anti-Cheat game (stand-in RustClient.exe)'
    $eacGame = Join-Path (Split-Path -Parent $Game) 'RustClient.exe'
    Copy-Item -LiteralPath $Game -Destination $eacGame -Force
    $watchWas = (Get-ItemProperty -LiteralPath $key -Name WatchList -ErrorAction SilentlyContinue).WatchList
    $eacRows = [ordered]@{}
    foreach ($m in @(@('off', 'False'), @('on', 'True'))) {
        Stop-Tb
        foreach ($kv in @{ WatchList = 'cs2.exe, RustClient.exe'; EacGames = $m[1]; EacConfirmed = $m[1]; GameSetsOn = 'True'; GameSetsMask = '2' }.GetEnumerator()) { Set-ItemProperty -LiteralPath $key -Name $kv.Key -Value $kv.Value -Type String }
        $mark = if (Test-Path -LiteralPath $logFile) { (Get-Item -LiteralPath $logFile).Length } else { 0 }
        Start-Tb
        $o = Join-Path $Out "eac-$($m[0]).json"
        $g = Start-Process -FilePath $eacGame -ArgumentList '--seconds', 35, '--skip', 15, '--out', "`"$o`"" -PassThru
        if (-not $g.WaitForExit(95000)) { $g.Kill() }
        $d = Get-Content -LiteralPath $o -Raw | ConvertFrom-Json
        $all = ($d.on_cpu | Measure-Object -Sum).Sum
        Start-Sleep -Seconds 2
        $fs = [IO.File]::Open($logFile, 'Open', 'Read', 'ReadWrite'); [void]$fs.Seek([Math]::Min($mark, $fs.Length), 'Begin')
        $sr = New-Object IO.StreamReader($fs); $t = $sr.ReadToEnd(); $sr.Dispose(); $fs.Dispose()
        $eacRows[$m[0]] = [pscustomobject]@{ Took = [bool]($t -match 'Game: RustClient\.exe'); Cpu = [math]::Round(100.0 * $d.on_cpu[1] / [math]::Max(1, $all), 1) }
        Log ("  {0}: taken {1}, {2}% on processor 1" -f $m[0], $eacRows[$m[0]].Took, $eacRows[$m[0]].Cpu)
    }
    Stop-Tb
    foreach ($kv in @{ EacGames = 'False'; EacConfirmed = 'False'; GameSetsOn = 'False'; WatchList = $(if ($watchWas) { $watchWas } else { 'cs2.exe' }) }.GetEnumerator()) { Set-ItemProperty -LiteralPath $key -Name $kv.Key -Value $kv.Value -Type String }
    # System threads without a game ("always while on"): lowered with no game running; after a hard kill of the Toolbox
    # (a crash) the next start, with the switch off, gives everything back.
    Log 'System threads without a game'
    Stop-Tb
    function Prios { $h = @{}; foreach ($p in Get-Process -Name explorer, svchost, conhost, dwm, RuntimeBroker, sihost -ErrorAction SilentlyContinue) { foreach ($t in $p.Threads) { try { $h["$($p.Id)/$($t.Id)"] = [int]$t.BasePriority } catch { } } }; $h }
    $p0 = Prios
    foreach ($kv in @{ SysThreadsStrict = 'True'; SysThreadsConfirmed = 'True'; SysThreadsMode = 'always'; SysAlwaysConfirmed = 'True' }.GetEnumerator()) { Set-ItemProperty -LiteralPath $key -Name $kv.Key -Value $kv.Value -Type String }
    Start-Process -FilePath $Toolbox -ArgumentList '--autostart' | Out-Null
    Start-Sleep -Seconds 35
    $p1 = Prios
    Get-Process -Name DomainScheduler | Stop-Process -Force
    Start-Sleep -Seconds 2
    Set-ItemProperty -LiteralPath $key -Name 'SysThreadsStrict' -Value 'False' -Type String
    Set-ItemProperty -LiteralPath $key -Name 'SysThreadsMode' -Value 'game' -Type String
    Start-Process -FilePath $Toolbox -ArgumentList '--autostart' | Out-Null
    Start-Sleep -Seconds 25
    $p2 = Prios
    $alwaysLow = @($p0.Keys | Where-Object { $p1.ContainsKey($_) -and $p1[$_] -lt $p0[$_] })
    $alwaysLeft = @($alwaysLow | Where-Object { $p2.ContainsKey($_) -and $p2[$_] -ne $p0[$_] })
    Log ("  threads seen {0}, lowered {1}, not back {2}" -f $p0.Count, $alwaysLow.Count, $alwaysLeft.Count)
}
finally { Stop-Tb }

$rows | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $Out 'lab-results.json') -Encoding UTF8
$fmt = { param($g, $f, $digits) $x = @($g | ForEach-Object { [double]$_.$f }); '{0} ({1} - {2})' -f [math]::Round(($x | Measure-Object -Average).Average, $digits), [math]::Round(($x | Measure-Object -Minimum).Minimum, $digits), [math]::Round(($x | Measure-Object -Maximum).Maximum, $digits) }
$md = New-Object System.Collections.Generic.List[string]
$md.Add("## Toolbox lab test")
$md.Add(("Toolbox {0}, {1}, {2} logical processors, {3} rounds, {4} s per run (first {5} s not counted). Mean (min - max)." -f (Get-Item -LiteralPath $Toolbox).VersionInfo.ProductVersion, $cpu.Name.Trim(), [Environment]::ProcessorCount, $Rounds, $Seconds, $Skip))
$md.Add('')
$md.Add('| Variant | Runs | Taken by Toolbox | FPS | 1% low | 0.1% low | Frames over 2x median | Longest frame, ms | Audio late p99, us | Toolbox CPU, % of one processor | Class | Main / render / audio priority |')
$md.Add('|---|---|---|---|---|---|---|---|---|---|---|---|')
foreach ($v in $names) {
    $g = @($rows | Where-Object Variant -eq $v); if (-not $g.Count) { continue }
    $md.Add(('| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} | {8} | {9} | {10} | {11} / {12} / {13} |' -f $v, $g.Count, (@($g | Where-Object Took).Count), (& $fmt $g 'Fps' 0), (& $fmt $g 'Low1' 0), (& $fmt $g 'Low01' 0), (& $fmt $g 'Over2x' 0), (& $fmt $g 'Max' 1), (& $fmt $g 'AudioP99' 0), (& $fmt $g 'ToolboxCpuPct' 2),
            (($g | ForEach-Object Class | Sort-Object -Unique) -join ','), (($g | ForEach-Object MainPrio | Sort-Object -Unique) -join ','), (($g | ForEach-Object RenderPrio | Sort-Object -Unique) -join ','), (($g | ForEach-Object AudioPrio | Sort-Object -Unique) -join ',')))
}
$md.Add('')
$md.Add('Class 32 = normal, 32768 = above normal. Priority 0 = normal, 1 = above normal, 2 = highest.')
$md | Set-Content -LiteralPath (Join-Path $Out 'lab-summary.md') -Encoding UTF8
if ($env:GITHUB_STEP_SUMMARY) { $md | Add-Content -LiteralPath $env:GITHUB_STEP_SUMMARY -Encoding UTF8 }
$md | ForEach-Object { Write-Host $_ }

# ---- Checks: what must hold on a real Windows for the build to be called working
$fail = New-Object System.Collections.Generic.List[string]
function Check([string]$name, [bool]$ok, [string]$detail) {
    Write-Host ("{0}  {1}  {2}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $name, $detail)
    if (-not $ok) { $fail.Add($name) }
}
$n = @($rows | Where-Object Variant -eq 'N'); $g = @($rows | Where-Object Variant -eq 'G'); $gs = @($rows | Where-Object Variant -eq 'GS')
Check 'every variant produced results' ($n.Count -eq $Rounds -and $g.Count -eq $Rounds -and $gs.Count -eq $Rounds) ("N {0}, G {1}, GS {2} of {3}" -f $n.Count, $g.Count, $gs.Count, $Rounds)
Check 'without the Toolbox the main thread keeps its priority' (@($n | Where-Object { $_.MainPrio -ne 0 }).Count -eq 0) (($n | ForEach-Object MainPrio) -join ',')
Check 'the game is taken by its name in every run' (@(@($g) + @($gs) | Where-Object { -not $_.Took }).Count -eq 0) ''
Check 'the factory rule puts the main thread on Highest' (@(@($g) + @($gs) | Where-Object { $_.MainPrio -ne 2 }).Count -eq 0) ((@($g) + @($gs) | ForEach-Object MainPrio) -join ',')
Check 'a thread without a rule keeps its priority' (@(@($g) + @($gs) | Where-Object { $_.RenderPrio -ne 0 }).Count -eq 0) ((@($g) + @($gs) | ForEach-Object RenderPrio) -join ',')
Check 'the process class stays Normal' (@(@($g) + @($gs) | Where-Object { $_.Class -ne 32 }).Count -eq 0) ((@($g) + @($gs) | ForEach-Object Class | Sort-Object -Unique) -join ',')
Check 'the system threads optimizer stays off unless switched on' (@($g | Where-Object SysOn).Count -eq 0) ''
Check 'the system threads optimizer works when switched on' (@($gs | Where-Object { -not $_.SysOn }).Count -eq 0) ''
Check 'the system threads optimizer puts everything back' (@($gs | Where-Object { -not $_.SysBack }).Count -eq 0) ''
Check 'the game mask keeps the game on its processors' ($maskRows['mask'] -ge 90 -and $maskRows['none'] -lt 80) ("without {0}%, with {1}%" -f $maskRows['none'], $maskRows['mask'])
Check 'the process affinity keeps the game on its processors' ($maskRows['affinity'] -ge 90) ("{0}%" -f $maskRows['affinity'])
Check 'a game started again is taken while the ended one is still held' ($re1 -and $re2) ("first {0}, second {1}" -f $re1, $re2)
Check 'system threads are lowered without a game in the always mode' ($alwaysLow.Count -gt 0) ("{0} threads" -f $alwaysLow.Count)
Check 'after a crash the next start gives those threads back' ($alwaysLeft.Count -eq 0) ("{0} left" -f $alwaysLeft.Count)
Check 'an Easy Anti-Cheat game is left alone without consent' (-not $eacRows['off'].Took -and $eacRows['off'].Cpu -lt 80) ("taken {0}, {1}%" -f $eacRows['off'].Took, $eacRows['off'].Cpu)
Check 'with consent it is taken and gets the mask' ($eacRows['on'].Took -and $eacRows['on'].Cpu -ge 90) ("taken {0}, {1}%" -f $eacRows['on'].Took, $eacRows['on'].Cpu)
Check 'no error and nothing left behind in the log' (@($rows | Where-Object Bad).Count -eq 0) ''
$sum = New-Object System.Collections.Generic.List[string]
$sum.Add(''); $sum.Add('### Checks'); $sum.Add($(if ($fail.Count) { "FAILED: " + ($fail -join '; ') } else { 'All checks passed.' }))
$sum | Add-Content -LiteralPath (Join-Path $Out 'lab-summary.md') -Encoding UTF8
if ($env:GITHUB_STEP_SUMMARY) { $sum | Add-Content -LiteralPath $env:GITHUB_STEP_SUMMARY -Encoding UTF8 }
if ($fail.Count) { exit 1 }
