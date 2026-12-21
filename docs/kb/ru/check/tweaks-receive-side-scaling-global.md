---
id: "tweaks-receive-side-scaling-global"
title: "Receive-side scaling выключен"
section: "check"
area: "third-party-tweaks"
order: 750
summary: "Get-NetOffloadGlobalSetting сообщает ReceiveSideScaling не Enabled: обработка приёма сети не распределяется по нескольким ядрам ни у одного адаптера."
sources: ["playbook/Executables/Check-DomainOS.ps1:910"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `Receive-side scaling (global)`

## Что это значит

Get-NetOffloadGlobalSetting сообщает ReceiveSideScaling не Enabled: обработка приёма сети не распределяется по нескольким ядрам ни у одного адаптера.

## Что делать

Вернуть (PowerShell от администратора): Set-NetOffloadGlobalSetting -ReceiveSideScaling Enabled

## Ожидается

`Enabled`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 910. Страница создана скриптом `tools/gen-kb.py`.
