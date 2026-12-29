---
id: "security-tamper-protection"
title: "Защита от подделки выключена"
section: "check"
area: "security"
order: 530
summary: "Защита от подделки Defender выключена, и программы с правами администратора могут менять его настройки."
sources: ["playbook/Executables/Check-DomainOS.ps1:803"]
generated: true
---

**Область проверки:** Безопасность  
**Статус:** WARN  
**Строка отчёта:** `Tamper Protection`

## Что это значит

Защита от подделки Defender выключена, и программы с правами администратора могут менять его настройки. Domain OS её не выключает. Ранние версии просили выключить Безопасность Windows на время установки, поэтому на ПК, установленном тогда, она может быть всё ещё выключена.

## Что делать

Безопасность Windows > Защита от вирусов и угроз > Управление настройками: включите (или выполните: start windowsdefender://threatsettings).

## Ожидается

`on`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 803. Страница создана скриптом `tools/gen-kb.py`.
