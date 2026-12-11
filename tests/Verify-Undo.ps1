<#
  Domain OS — checks, after "Undo Domain OS" and a restart, that every registry value, service and scheduled task
  is back to what it was BEFORE the first Domain OS install. READ ONLY: it changes nothing.

  Run in PowerShell as administrator:
      powershell -ExecutionPolicy Bypass -File .\Verify-Undo.ps1

  It reads the saved original state (%ProgramData%\Domain OS\Undo\state.original-restored-*.json — the copy Undo keeps
  after it finished — or state.original.json if Undo has not finished) and compares each item with this PC now.
  Since 2.5.3 a complete Undo deletes %ProgramData%\Domain OS: the original state is then read from the last line of
  the log Undo saved on the desktop ("Domain OS undo log.txt"). It also lists what Domain OS left on the PC
  (folders, tasks, Start menu, registry key, lock screen values).
  The report is printed and saved on the desktop as DomainOS-Verify-Undo.txt.
#>
$ErrorActionPreference = 'Continue'
$undoDir = Join-Path $env:ProgramData 'Domain OS\Undo'
$file = Get-ChildItem -LiteralPath $undoDir -Filter 'state.original-restored-*.json' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$mode = 'after Undo'
if (-not $file) { $file = Get-Item -LiteralPath (Join-Path $undoDir 'state.original.json') -ErrorAction SilentlyContinue; $mode = 'Undo NOT finished yet (comparing with the saved original anyway)' }
$state = $null
$deskLog = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Domain OS undo log.txt'
if (-not $file -and (Test-Path -LiteralPath $deskLog)) {
    # The last line of the desktop log is the saved original state in one line (Undo 2.5.3+).
    try { $state = (Get-Content -LiteralPath $deskLog -Encoding UTF8 | Select-Object -Last 1) | ConvertFrom-Json -ErrorAction Stop; $file = Get-Item -LiteralPath $deskLog; $mode = 'after Undo (state from the desktop log)' } catch { $state = $null }
}
if (-not $file) { Write-Host "No saved original state in $undoDir or $deskLog — nothing to compare." -ForegroundColor Red; Read-Host 'Press Enter to close' | Out-Null; exit 1 }

# Windows PowerShell 5.1 returns a JSON array as one object: enumerate.
if (-not $state) { $state = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8 | ConvertFrom-Json }
$lines = New-Object System.Collections.Generic.List[string]
$ok = 0; $diff = 0; $skip = 0
function Out-Line([string]$s, [string]$color = 'Gray') { $lines.Add($s); Write-Host $s -ForegroundColor $color }

Out-Line "Domain OS — Undo check, $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ($mode)"
Out-Line "Saved original: $($file.Name), saved $($state.saved), for user $($state.user), Windows build $($state.build)"
Out-Line "This PC now:    user $([Security.Principal.WindowsIdentity]::GetCurrent().Name), Windows build $((Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuild)"
Out-Line ''

function Get-Now([string]$path, [string]$name) {
    $hive = $path.Split('\')[0]; $sub = $path.Substring($hive.Length + 1)
    $base = switch ($hive) { 'HKLM' { [Microsoft.Win32.Registry]::LocalMachine } 'HKCU' { [Microsoft.Win32.Registry]::CurrentUser } default { $null } }
    $k = $base.OpenSubKey($sub, $false)
    if (-not $k) { return @{ exists = $false } }
    try {
        if ($k.GetValueNames() -notcontains $name) { return @{ exists = $false } }
        return @{ exists = $true; kind = $k.GetValueKind($name).ToString(); data = $k.GetValue($name, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) }
    } finally { $k.Close() }
}
function Show([object]$d) { if ($null -eq $d) { return '(empty)' }; if ($d -is [array]) { return ($d -join ',') }; return [string]$d }

Out-Line '== Registry values'
foreach ($r in @($state.registry | ForEach-Object { $_ })) {
    if ($r.unreadable) { $skip++; continue }
    $what = "$($r.path)\$($r.name)"
    try { $now = Get-Now $r.path $r.name } catch { $skip++; Out-Line "SKIP  $what | cannot read now: $($_.Exception.Message)" 'DarkYellow'; continue }
    if (-not $r.exists) {
        if (-not $now.exists) { $ok++ } else { $diff++; Out-Line "DIFF  $what | before: not there | now: $($now.kind) $(Show $now.data)" 'Yellow' }
    } else {
        if ($now.exists -and (Show $now.data) -eq (Show $r.data)) { $ok++ }
        else { $diff++; Out-Line "DIFF  $what | before: $($r.kind) $(Show $r.data) | now: $(if ($now.exists) { "$($now.kind) $(Show $now.data)" } else { 'not there' })" 'Yellow' }
    }
}
Out-Line '== Services (start type)'
foreach ($s in @($state.services | ForEach-Object { $_ })) {
    if ($s.unreadable) { $skip++; continue }
    $p = "HKLM:\SYSTEM\CurrentControlSet\Services\$($s.name)"
    if (-not (Test-Path -LiteralPath $p)) { $diff++; Out-Line "DIFF  service $($s.name) | before: start $($s.start) | now: service missing" 'Yellow'; continue }
    $start = (Get-ItemProperty -LiteralPath $p -Name Start -ErrorAction SilentlyContinue).Start
    if ([int]$start -eq [int]$s.start) { $ok++ } else { $diff++; Out-Line "DIFF  service $($s.name) | before: start $($s.start) | now: start $start" 'Yellow' }
}
Out-Line '== Scheduled tasks (enabled / disabled)'
foreach ($t in @($state.tasks | ForEach-Object { $_ })) {
    $folder = $t.path.Substring(0, $t.path.LastIndexOf('\') + 1); $name = $t.path.Substring($t.path.LastIndexOf('\') + 1)
    $task = Get-ScheduledTask -TaskPath $folder -TaskName $name -ErrorAction SilentlyContinue
    if (-not $task) { $skip++; Out-Line "SKIP  task $($t.path) | not on this Windows now" 'DarkYellow'; continue }
    $en = $task.State -ne 'Disabled'
    if ($en -eq [bool]$t.enabled) { $ok++ } else { $diff++; Out-Line "DIFF  task $($t.path) | before: $(if ($t.enabled) {'enabled'} else {'disabled'}) | now: $(if ($en) {'enabled'} else {'disabled'})" 'Yellow' }
}
Out-Line '== What Domain OS left on the PC (after a complete Undo and a restart there should be nothing)'
$left = 0
foreach ($d in (Join-Path $env:ProgramFiles 'Domain OS'), (Join-Path $env:ProgramData 'Domain OS'), (Join-Path $env:ProgramData 'Domain OS Toolbox'), (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Domain OS'), (Join-Path $env:SystemRoot 'Web\Wallpaper\Domain OS'), (Join-Path $env:SystemRoot 'Web\Wallpaper\Domain OS Light')) {
    if (Test-Path -LiteralPath $d) { $left++; Out-Line "LEFT  $d" 'Yellow' }
}
if (Test-Path 'HKLM:\SOFTWARE\Domain OS') { $left++; Out-Line 'LEFT  HKLM\SOFTWARE\Domain OS' 'Yellow' }
foreach ($t in @(Get-ScheduledTask -TaskPath '\Domain OS\' -ErrorAction SilentlyContinue) + @(Get-ScheduledTask -TaskName 'DomainScheduler', 'Domain OS cleanup after Undo' -ErrorAction SilentlyContinue)) { $left++; Out-Line "LEFT  task $($t.TaskPath)$($t.TaskName)" 'Yellow' }
$cdm = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -ErrorAction SilentlyContinue
Out-Line ("INFO  lock screen: RotatingLockScreenEnabled = {0}, RotatingLockScreenOverlayEnabled = {1} (1 or not there = Windows Spotlight)" -f $(if ($null -ne $cdm.RotatingLockScreenEnabled) { $cdm.RotatingLockScreenEnabled } else { 'not there' }), $(if ($null -ne $cdm.RotatingLockScreenOverlayEnabled) { $cdm.RotatingLockScreenOverlayEnabled } else { 'not there' }))
if ($left -eq 0) { Out-Line 'Nothing left.' 'Green' }
Out-Line ''
Out-Line "Result: $ok back as before, $diff different, $skip skipped, $left Domain OS item(s) left" $(if ($diff -eq 0) { 'Green' } else { 'Yellow' })
if ($diff -gt 0) { Out-Line 'A DIFF can be normal when you (or Windows itself, e.g. ContentDeliveryManager, after updates) changed that setting since the install. Send this file if unsure.' }
$out = Join-Path ([Environment]::GetFolderPath('Desktop')) 'DomainOS-Verify-Undo.txt'
$lines | Set-Content -LiteralPath $out -Encoding UTF8
Write-Host "Saved: $out"
if ($Host.Name -eq 'ConsoleHost') { Write-Host ''; Read-Host 'Press Enter to close' | Out-Null }
