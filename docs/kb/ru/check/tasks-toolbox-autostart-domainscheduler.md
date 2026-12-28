---
id: "tasks-toolbox-autostart-domainscheduler"
title: "Автозапуск Toolbox неверен или отсутствует"
section: "check"
area: "domain-os-scheduled-tasks"
order: 390
summary: "Toolbox (%ProgramFiles%\\Domain OS\\DomainScheduler.exe) установлен."
sources: ["playbook/Executables/Check-DomainOS.ps1:693", "playbook/Executables/Check-DomainOS.ps1:694"]
generated: true
---

**Область проверки:** Задачи Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `Toolbox autostart \DomainScheduler`

## Что это значит

Toolbox (%ProgramFiles%\Domain OS\DomainScheduler.exe) установлен. FAIL: задача \DomainScheduler запускает другой файл, или задачи нет, хотя опция приложения Domain OS выбрана, и Toolbox не запускается вместе с Windows.

## Что делать

Установите Domain OS снова через Domain OS Setup с отмеченным приложением Domain OS.

## Ожидается

`registered`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 693, 694. Страница создана скриптом `tools/gen-kb.py`.
