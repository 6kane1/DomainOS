---
id: "tweaks-windows-list-of-vulnerable-drivers-vulnerabledri"
title: "Список уязвимых драйверов выключен"
section: "check"
area: "third-party-tweaks"
order: 630
summary: "VulnerableDriverBlocklistEnable = 0 в HKLM\\SYSTEM\\CurrentControlSet\\Control\\CI\\Config."
sources: ["playbook/Executables/Check-DomainOS.ps1:849"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `Windows' list of vulnerable drivers (VulnerableDriverBlocklistEnable)`

## Что это значит

VulnerableDriverBlocklistEnable = 0 в HKLM\SYSTEM\CurrentControlSet\Control\CI\Config. Windows больше не отказывает драйверам, которые известны как используемые во вред (при включённой целостности памяти список применяется всё равно). Ни Domain OS, ни Toolbox это не задают.

## Что делать

Вернуть: reg add "HKLM\SYSTEM\CurrentControlSet\Control\CI\Config" /v VulnerableDriverBlocklistEnable /t REG_DWORD /d 1 /f, затем перезагрузка

## Ожидается

`1 or missing`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 849. Страница создана скриптом `tools/gen-kb.py`.
