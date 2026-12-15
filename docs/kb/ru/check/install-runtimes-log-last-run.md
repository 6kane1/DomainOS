---
id: "install-runtimes-log-last-run"
title: "Установка библиотек не удалась"
section: "check"
area: "installed-version-and-logs"
order: 470
summary: "В последнем запуске %ProgramData%\\Domain OS\\Logs\\runtimes.log есть строка FAILED: одна из библиотек (Visual C++, DirectX, 7-Zip) не установилась."
sources: ["playbook/Executables/Check-DomainOS.ps1:734"]
generated: true
---

**Область проверки:** Версия и журналы  
**Статус:** WARN  
**Строка отчёта:** `runtimes.log (last run)`

## Что это значит

В последнем запуске %ProgramData%\Domain OS\Logs\runtimes.log есть строка FAILED: одна из библиотек (Visual C++, DirectX, 7-Zip) не установилась. Обычно не было интернета или не удалась загрузка.

## Что делать

Пуск > Domain OS > Install runtimes: установка попробует снова.

## Ожидается

`no FAILED line`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 734. Страница создана скриптом `tools/gen-kb.py`.
