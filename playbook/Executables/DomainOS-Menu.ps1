<#
  Domain OS - what the right-click menu entries do (since 2.4.15; the entries: Set-ContextMenu.ps1).
  Started by Windows from the menu, as the user, without a console window. Each action is small and never deletes:
    Hash            SHA-256 of the file, copied to the clipboard and shown
    Unblock         removes the "downloaded from the internet" mark (Unblock-File)
    AdminTerminal   Windows Terminal (else PowerShell) as administrator, in that folder (Windows asks for the rights)
    Hidden          hidden files shown or hidden again (Explorer setting "Hidden items"), open folders refreshed
    RestartExplorer Explorer closed and started again (the taskbar, the desktop and folder windows come back)
    CloseHung       lists the programs Windows marks "Not responding" and closes them after a yes
#>
[CmdletBinding()]
param([Parameter(Mandatory)][ValidateSet('Hash', 'Unblock', 'AdminTerminal', 'Hidden', 'RestartExplorer', 'CloseHung')][string]$Action, [string]$Path)

$ErrorActionPreference = 'Stop'
$ru = (Get-UICulture).Name -like 'ru*'
function T([string]$en, [string]$rus) { if ($ru) { $rus } else { $en } }
function Show([string]$text, [string]$icon = 'Information') {
    Add-Type -AssemblyName System.Windows.Forms
    [void][System.Windows.Forms.MessageBox]::Show($text, 'Domain OS', 'OK', $icon)
}
try {
    switch ($Action) {
        'Hash' {
            $h = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
            Set-Clipboard -Value $h
            Show ((T "SHA-256 of {0}:`n`n{1}`n`nCopied to the clipboard." "SHA-256 файла {0}:`n`n{1}`n`nСкопировано в буфер обмена.") -f (Split-Path -Leaf $Path), $h)
        }
        'Unblock' {
            Unblock-File -LiteralPath $Path
            Show ((T '{0}: the "downloaded from the internet" mark is removed.' '{0}: отметка «скачан из интернета» снята.') -f (Split-Path -Leaf $Path))
        }
        'AdminTerminal' {
            $dir = if ($Path -and (Test-Path -LiteralPath $Path -PathType Container)) { $Path } else { $env:USERPROFILE }
            if ($dir.EndsWith('\')) { $dir += '.' }   # "C:\" would end the quoted argument early
            $wt = Get-Command wt.exe -ErrorAction SilentlyContinue
            if ($wt) { Start-Process -FilePath $wt.Source -Verb RunAs -ArgumentList @('-d', "`"$dir`"") }
            else {
                $q = $dir -replace "'", "''"
                Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe') -Verb RunAs -ArgumentList @('-NoExit', '-Command', "Set-Location -LiteralPath '$q'")
            }
        }
        'Hidden' {
            $k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
            $now = (Get-ItemProperty -LiteralPath $k -Name Hidden -ErrorAction SilentlyContinue).Hidden
            Set-ItemProperty -LiteralPath $k -Name Hidden -Value $(if ($now -eq 1) { 2 } else { 1 }) -Type DWord
            foreach ($w in @((New-Object -ComObject Shell.Application).Windows())) { try { $w.Refresh() } catch { } }
        }
        'RestartExplorer' {
            Get-Process explorer -ErrorAction SilentlyContinue | Stop-Process -Force
            Start-Sleep -Seconds 2
            if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process (Join-Path $env:SystemRoot 'explorer.exe') }
        }
        'CloseHung' {
            # taskkill's own text is translated (there is no "PID" to count in Russian): the programs are listed as CSV
            # first, then closed by number. Windows marks a program that is only busy (a game that loads) the same way, so
            # the names are shown and nothing is closed without a yes.
            $hung = @(& (Join-Path $env:SystemRoot 'System32\tasklist.exe') /fi 'STATUS eq NOT RESPONDING' /fo csv /nh 2>$null | Where-Object { $_ -match '^"([^"]+)","(\d+)"' } | ForEach-Object { [pscustomobject]@{ Name = $Matches[1]; Id = [int]$Matches[2] } })
            if ($hung.Count -eq 0) { Show (T 'No program is marked "Not responding".' 'Зависших программ нет.'); exit 0 }
            $list = ($hung | ForEach-Object { $_.Name }) -join "`n"
            Add-Type -AssemblyName System.Windows.Forms
            $ask = (T "Windows marks these programs as not responding:`n`n{0}`n`nClose them? What is not saved is lost. A game that is loading can look like this too." "Windows считает, что эти программы не отвечают:`n`n{0}`n`nЗакрыть их? Несохранённое пропадёт. Игра во время загрузки может выглядеть так же.") -f $list
            if ([System.Windows.Forms.MessageBox]::Show($ask, 'Domain OS', 'YesNo', 'Question') -ne 'Yes') { exit 0 }
            $n = 0
            foreach ($h in $hung) { & (Join-Path $env:SystemRoot 'System32\taskkill.exe') /f /pid $h.Id 2>&1 | Out-Null; if ($LASTEXITCODE -eq 0) { $n++ } }
            Show ((T 'Closed: {0} of {1}.' 'Закрыто: {0} из {1}.') -f $n, $hung.Count)
        }
    }
    exit 0
} catch {
    Show ((T 'Could not do it: {0}' 'Не получилось: {0}') -f $_.Exception.Message) 'Warning'
    exit 1
}
