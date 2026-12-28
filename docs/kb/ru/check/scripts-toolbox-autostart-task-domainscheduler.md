---
id: "scripts-toolbox-autostart-task-domainscheduler"
title: "Задача автозапуска Toolbox отсутствует или неверна"
section: "check"
area: "script-results"
order: 140
summary: "С опцией приложения Domain OS (Toolbox) установка регистрирует задачу \\DomainScheduler, которая запускает %ProgramFiles%\\Domain OS\\DomainScheduler.exe при входе."
sources: ["playbook/Executables/Check-DomainOS.ps1:492", "playbook/Executables/Check-DomainOS.ps1:493"]
generated: true
---

**Область проверки:** Результаты скриптов  
**Статус:** FAIL  
**Строка отчёта:** `Toolbox autostart task \DomainScheduler`

## Что это значит

С опцией приложения Domain OS (Toolbox) установка регистрирует задачу \DomainScheduler, которая запускает %ProgramFiles%\Domain OS\DomainScheduler.exe при входе. FAIL: задача не зарегистрирована или запускает другой файл.

## Что делать

Установите Domain OS снова через Domain OS Setup с отмеченным приложением Domain OS.

## Ожидается

`registered`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 492, 493. Страница создана скриптом `tools/gen-kb.py`.
