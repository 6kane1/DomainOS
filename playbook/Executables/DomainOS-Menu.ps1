<#
  Domain OS - what the right-click menu entries do (since 2.4.15; the entries: Set-ContextMenu.ps1).
  Started by Windows from the menu, as the user, without a console window. Each action is small and never deletes:
    Hash            SHA-256 of the file, copied to the clipboard and shown
    Unblock         removes the "downloaded from the internet" mark (Unblock-File)
    AdminTerminal   Windows Terminal (else PowerShell) as administrator, in that folder (Windows asks for the rights)
    Hidden          hidden files shown or hidden again (Explorer setting "Hidden items"), open folders refreshed
    RestartExplorer Explorer closed and started again (the taskbar, the desktop and folder windows come back)
    CloseHung       closes only the programs Windows marks "Not responding" (taskkill status filter)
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
            $out = & (Join-Path $env:SystemRoot 'System32\taskkill.exe') /f /fi 'STATUS eq NOT RESPONDING' 2>&1 | Out-String
            $n = ([regex]::Matches($out, 'PID')).Count
            Show $(if ($n) { (T 'Closed {0} program(s) that did not respond.' 'Закрыто зависших программ: {0}.') -f $n } else { T 'No program is marked "Not responding".' 'Зависших программ нет.' })
        }
    }
    exit 0
} catch {
    Show ((T 'Could not do it: {0}' 'Не получилось: {0}') -f $_.Exception.Message) 'Warning'
    exit 1
}
