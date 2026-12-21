<#
  Domain OS - extra right-click menu entries (since 2.4.15, owner 2026-12-07).

  Adds, for the installing account only (HKCU\Software\Classes, the place Windows reads per-user menu entries from):
    files:                   "SHA-256 checksum" (to the clipboard) and "Unblock" (the "downloaded from the internet" mark)
    folders and their empty  "Terminal here as administrator" (Windows Terminal, else PowerShell) and
    space:                   "Show / hide hidden files"
    desktop:                 a "Domain OS" submenu: restart Explorer, close programs that do not respond, open Toolbox
  Every entry runs DomainOS-Menu.ps1 without a console window (conhost --headless). It is the one script Domain OS
  keeps on the PC (owner 2026-12-15): Program Files\Domain OS\DomainOS-Menu.ps1, where only administrators can write. Nothing is deleted
  or forced: "close programs that do not respond" closes only those Windows itself marks "Not responding".
  The texts follow the Windows display language at install time (Russian or English).
  "Undo Domain OS" (or -Restore) removes every key it added (marker Undo\contextmenu.flag); the full Windows 10 style
  menu (interface.yml) is a separate switch and is not touched here.

  Exit code: 0 = done (a single entry that fails is logged, the rest stay); 1 = nothing could be written.
  Log: %ProgramData%\Domain OS\Logs\install.log
#>
[CmdletBinding()]
param([switch]$Restore)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'DomainOS-Common.ps1')
$log = Join-Path $DomainOSData 'Logs\install.log'
function Write-Log([string]$text) { try { Add-Content -Path $log -Value ('{0:yyyy-MM-dd HH:mm:ss}  [ContextMenu] {1}' -f (Get-Date), $text) -Encoding UTF8 } catch { }; Write-Host $text }
$mark = Join-Path $DomainOSData 'Undo\contextmenu.flag'
$cls = 'HKCU:\Software\Classes'
# every key this script creates (Undo removes exactly these; each name starts with DomainOS, so nothing of Windows or
# of other programs is ever touched)
$keys = @(
    "$cls\*\shell\DomainOS.Hash", "$cls\*\shell\DomainOS.Unblock",
    "$cls\Directory\shell\DomainOS.AdminTerminal", "$cls\Directory\Background\shell\DomainOS.AdminTerminal",
    "$cls\Directory\shell\DomainOS.Hidden", "$cls\Directory\Background\shell\DomainOS.Hidden",
    "$cls\DesktopBackground\Shell\DomainOS"
)

try {
    New-Item -ItemType Directory -Force -Path (Join-Path $DomainOSData 'Logs'), (Join-Path $DomainOSData 'Undo') | Out-Null
    if ($Restore) {
        $left = 0
        foreach ($k in $keys) {
            if (Test-Path -LiteralPath $k) { try { Remove-Item -LiteralPath $k -Recurse -Force -ErrorAction Stop } catch { $left++; Write-Log "FAILED to remove $k : $($_.Exception.Message)" } }
        }
        Remove-Item -LiteralPath $mark -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath (Join-Path $env:ProgramFiles 'Domain OS\DomainOS-Menu.ps1') -Force -ErrorAction SilentlyContinue
        Write-Log 'Right-click menu entries removed'
        if ($left) { exit 1 } else { exit 0 }
    }
    $ru = (Get-UICulture).Name -like 'ru*'
    function T([string]$en, [string]$rus) { if ($ru) { $rus } else { $en } }
    $app = Join-Path $env:ProgramFiles 'Domain OS'
    $menuPs = Join-Path $app 'DomainOS-Menu.ps1'
    New-Item -ItemType Directory -Force -Path $app | Out-Null
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'DomainOS-Menu.ps1') -Destination $menuPs -Force
    $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $conhost = Join-Path $env:SystemRoot 'System32\conhost.exe'
    function Cmd([string]$action, [string]$arg) {   # no console window: conhost --headless hosts PowerShell invisibly
        $c = "`"$conhost`" --headless `"$ps`" -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -STA -File `"$menuPs`" -Action $action"
        if ($arg) { $c += " -Path `"$arg`"" }
        return $c
    }
    function Add-Verb([string]$key, [string]$text, [string]$icon, [string]$command, [switch]$Shield) {
        New-Item -Path "$key\command" -Force | Out-Null
        Set-ItemProperty -LiteralPath $key -Name 'MUIVerb' -Value $text
        if ($icon) { Set-ItemProperty -LiteralPath $key -Name 'Icon' -Value $icon }
        if ($Shield) { Set-ItemProperty -LiteralPath $key -Name 'HasLUAShield' -Value '' }
        Set-ItemProperty -LiteralPath "$key\command" -Name '(default)' -Value $command
    }
    Set-Content -LiteralPath $mark -Value 'context menu entries added' -Encoding UTF8   # first, so Undo finds even a half-done run
    $bad = 0
    $items = @(
        @{ k = "$cls\*\shell\DomainOS.Hash"; t = (T 'SHA-256 checksum' 'Контрольная сумма SHA-256'); i = 'imageres.dll,-5340'; c = (Cmd 'Hash' '%1') },
        @{ k = "$cls\*\shell\DomainOS.Unblock"; t = (T 'Unblock (downloaded from the internet)' 'Разблокировать (скачан из интернета)'); i = 'imageres.dll,-1028'; c = (Cmd 'Unblock' '%1') },
        @{ k = "$cls\Directory\shell\DomainOS.AdminTerminal"; t = (T 'Terminal here as administrator' 'Терминал здесь от администратора'); i = 'imageres.dll,-5323'; c = (Cmd 'AdminTerminal' '%1'); s = $true },
        @{ k = "$cls\Directory\Background\shell\DomainOS.AdminTerminal"; t = (T 'Terminal here as administrator' 'Терминал здесь от администратора'); i = 'imageres.dll,-5323'; c = (Cmd 'AdminTerminal' '%V'); s = $true },
        @{ k = "$cls\Directory\shell\DomainOS.Hidden"; t = (T 'Show or hide hidden files' 'Показать или скрыть скрытые файлы'); i = 'imageres.dll,-5314'; c = (Cmd 'Hidden' '') },
        @{ k = "$cls\Directory\Background\shell\DomainOS.Hidden"; t = (T 'Show or hide hidden files' 'Показать или скрыть скрытые файлы'); i = 'imageres.dll,-5314'; c = (Cmd 'Hidden' '') }
    )
    foreach ($it in $items) {
        try { Add-Verb $it.k $it.t $it.i $it.c -Shield:([bool]$it.s) } catch { $bad++; Write-Log "FAILED $($it.k): $($_.Exception.Message)" }
    }
    # the desktop's "Domain OS" submenu: SubCommands (empty) makes Windows read the entries from its own shell subkey
    try {
        $d = "$cls\DesktopBackground\Shell\DomainOS"
        New-Item -Path "$d\shell" -Force | Out-Null
        Set-ItemProperty -LiteralPath $d -Name 'MUIVerb' -Value 'Domain OS'
        Set-ItemProperty -LiteralPath $d -Name 'SubCommands' -Value ''
        $tb = Join-Path $app 'DomainScheduler.exe'
        if (Test-Path -LiteralPath $tb) { Set-ItemProperty -LiteralPath $d -Name 'Icon' -Value "`"$tb`",0" }
        Add-Verb "$d\shell\a.RestartExplorer" (T 'Restart Explorer' 'Перезапустить Проводник') 'imageres.dll,-5308' (Cmd 'RestartExplorer' '')
        Add-Verb "$d\shell\b.CloseHung" (T 'Close programs that do not respond' 'Закрыть зависшие программы') 'imageres.dll,-98' (Cmd 'CloseHung' '')
        Add-Verb "$d\shell\c.Toolbox" (T 'Open Toolbox' 'Открыть Toolbox') $(if (Test-Path -LiteralPath $tb) { "`"$tb`",0" } else { '' }) "`"$tb`""
    } catch { $bad++; Write-Log "FAILED desktop submenu: $($_.Exception.Message)" }
    Write-Log "Right-click menu entries added ($(7 - $bad) of 7 groups)"
    if ($bad -ge 7) { exit 1 } else { exit 0 }
} catch {
    Write-Log "FAILED: $($_.Exception.Message)"
    exit 1
}
