---
id: "scripts-toolbox-program"
title: "Файл программы Toolbox отсутствует"
section: "check"
area: "script-results"
order: 150
summary: "Задача автозапуска Toolbox есть и указывает на %ProgramFiles%\\Domain OS\\DomainScheduler.exe, но самого файла нет."
sources: ["playbook/Executables/Check-DomainOS.ps1:489"]
generated: true
---

**Область проверки:** Результаты скриптов  
**Статус:** FAIL  
**Строка отчёта:** `Toolbox program`

## Что это значит

Задача автозапуска Toolbox есть и указывает на %ProgramFiles%\Domain OS\DomainScheduler.exe, но самого файла нет. Toolbox при входе не запустится.

## Что делать

Примените плейбук снова с отмеченным приложением Domain OS.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 489. Страница создана скриптом `tools/gen-kb.py`.
