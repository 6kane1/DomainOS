---
id: "install-runtimes-log-last-run"
title: "Установка библиотек не удалась"
section: "check"
area: "installed-version-and-logs"
order: 470
summary: "В последнем запуске %ProgramData%\\Domain OS\\Logs\\runtimes.log есть строка FAILED: одна из библиотек (Visual C++, DirectX, 7-Zip) не установилась."
sources: ["playbook/Executables/Check-DomainOS.ps1:738"]
generated: true
---

**Область проверки:** Версия и журналы  
**Статус:** WARN  
**Строка отчёта:** `runtimes.log (last run)`

## Что это значит

В последнем запуске %ProgramData%\Domain OS\Logs\runtimes.log есть строка FAILED: одна из библиотек (Visual C++, DirectX, 7-Zip) не установилась. Обычно не было интернета или не удалась загрузка.

## Что делать

`DomainOS-Setup.exe --silent` (от администратора) ставит заново с опциями этого ПК и пробует загрузки снова; следующее обновление тоже.

## Ожидается

`no FAILED line`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 738. Страница создана скриптом `tools/gen-kb.py`.
