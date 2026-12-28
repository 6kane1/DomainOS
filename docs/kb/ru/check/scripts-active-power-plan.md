---
id: "scripts-active-power-plan"
title: "Активная схема питания не Domain OS"
section: "check"
area: "script-results"
order: 110
summary: "С опцией power-plan установка делает активной схему Domain OS (beff29ce-3f07-4f91-88d1-8ca5023c6112), а проверка читает powercfg /getactivescheme."
sources: ["playbook/Executables/Check-DomainOS.ps1:460", "playbook/Executables/Check-DomainOS.ps1:462"]
generated: true
---

**Область проверки:** Результаты скриптов  
**Статус:** WARN/FAIL  
**Строка отчёта:** `Active power plan`

## Что это значит

С опцией power-plan установка делает активной схему Domain OS (beff29ce-3f07-4f91-88d1-8ca5023c6112), а проверка читает powercfg /getactivescheme. WARN: powercfg не ответил за 30 секунд. FAIL (в проверке в конце установки): активна другая схема. В последующих проверках другая схема показывается как INFO, потому что выбор схемы это решение пользователя.

## Что делать

WARN: запустите проверку ещё раз. FAIL: выберите схему Domain OS (Панель управления > Электропитание или powercfg /setactive beff29ce-3f07-4f91-88d1-8ca5023c6112) либо установите Domain OS снова через Domain OS Setup.

## Ожидается

`Domain OS (<plan>)`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 460, 462. Страница создана скриптом `tools/gen-kb.py`.
