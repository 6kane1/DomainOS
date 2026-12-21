---
id: "tasks-domain-os-toolbox"
title: "Toolbox не установлен"
section: "check"
area: "domain-os-scheduled-tasks"
order: 400
summary: "При установке была выбрана опция приложения Domain OS, но файла %ProgramFiles%\\Domain OS\\DomainScheduler.exe нет."
sources: ["playbook/Executables/Check-DomainOS.ps1:694"]
generated: true
---

**Область проверки:** Задачи Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `Domain OS Toolbox`

## Что это значит

При установке была выбрана опция приложения Domain OS, но файла %ProgramFiles%\Domain OS\DomainScheduler.exe нет.

## Что делать

Примените плейбук снова с отмеченным приложением Domain OS.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 694. Страница создана скриптом `tools/gen-kb.py`.
