<#
  Domain OS Setup, button "Archive": one zip on the desktop for the help channel. Reads only.
  Inside: the newest Check Domain OS report, the Domain OS logs, history.log, the chosen options, drivers, running
  processes (names only) and the basic facts of the PC. The user name, the PC name and the account SID are replaced in
  every text, and nothing else of the person is collected: no files, no browser data, no network addresses.
#>
$ErrorActionPreference = 'Stop'
$data = Join-Path $env:ProgramData 'Domain OS'
$desk = [Environment]::GetFolderPath('Desktop')
$tmp = Join-Path $env:SystemRoot ('Temp\DomainOS-Support-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    $me = [Security.Principal.WindowsIdentity]::GetCurrent()
    $hide = @()
    foreach ($n in @($me.User.Value, $env:COMPUTERNAME, $env:USERNAME, (Split-Path -Leaf $env:USERPROFILE))) { if ($n -and $n.Length -ge 2 -and $hide -notcontains $n) { $hide += $n } }
    function Save-Text([string]$name, $lines) {
        $t = (@($lines) | ForEach-Object { [string]$_ }) -join "`r`n"
        foreach ($h in $hide) { $t = [regex]::Replace($t, '(?<![A-Za-z0-9])' + [regex]::Escape($h) + '(?![A-Za-z0-9])', $(if ($h -eq $env:COMPUTERNAME) { 'PC' } elseif ($h -like 'S-1-*') { 'SID' } else { 'USER' }), 'IgnoreCase') }
        [IO.File]::WriteAllText((Join-Path $tmp $name), $t, (New-Object Text.UTF8Encoding $true))
    }
    foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $data 'Logs') -Filter '*.log' -File -ErrorAction SilentlyContinue)) { Save-Text $f.Name (Get-Content -LiteralPath $f.FullName -Encoding UTF8 -Tail 6000) }
    $h = Join-Path $data 'history.log'
    if (Test-Path -LiteralPath $h) { Save-Text 'history.log' (Get-Content -LiteralPath $h -Encoding UTF8) }
    $c = Join-Path $data 'Setup\check.json'
    if (Test-Path -LiteralPath $c) { Save-Text 'check.json' (Get-Content -LiteralPath $c -Encoding UTF8) }
    $r = @(Get-ChildItem -LiteralPath $desk -Filter 'Domain OS check*.txt' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)[0]
    if ($r) { Save-Text 'check.txt' (Get-Content -LiteralPath $r.FullName -Encoding UTF8) }
    $o = Get-Item -LiteralPath 'HKLM:\SOFTWARE\Domain OS\Options' -ErrorAction SilentlyContinue
    if ($o) { Save-Text 'options.txt' ($o.GetValueNames() | Sort-Object) }
    $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $pc = @("Windows $($cv.DisplayVersion) $($cv.CurrentBuild).$($cv.UBR) $($cv.EditionID)")
    $pc += @(Get-CimInstance Win32_Processor | ForEach-Object { "CPU: $($_.Name)" })
    $pc += @(Get-CimInstance Win32_VideoController | ForEach-Object { "GPU: $($_.Name) $($_.DriverVersion)" })
    $pc += @(Get-CimInstance Win32_BaseBoard | ForEach-Object { "Board: $($_.Manufacturer) $($_.Product)" })
    $pc += "Memory: $([Math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)) GB"
    Save-Text 'pc.txt' $pc
    Save-Text 'drivers.txt' (Get-CimInstance Win32_PnPSignedDriver | Where-Object { $_.DriverProviderName -and $_.DriverProviderName -ne 'Microsoft' } | Sort-Object DeviceName | ForEach-Object { "$($_.DeviceName) | $($_.DriverProviderName) | $($_.DriverVersion)" })
    Save-Text 'processes.txt' (Get-Process | Group-Object ProcessName | Sort-Object Name | ForEach-Object { "$($_.Name) x$($_.Count)" })
    $zip = Join-Path $desk ('Domain OS support {0:yyyy-MM-dd HH-mm}.zip' -f (Get-Date))
    Compress-Archive -Path (Join-Path $tmp '*') -DestinationPath $zip -Force
    Write-Host $zip
    exit 0
} catch { Write-Host $_.Exception.Message; exit 1 } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
