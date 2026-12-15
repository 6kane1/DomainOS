---
id: "security-tamper-protection"
title: "Защита от подделки выключена"
section: "check"
area: "security"
order: 530
summary: "Защита от подделки Defender выключена, и программы с правами администратора могут менять его настройки."
sources: ["playbook/Executables/Check-DomainOS.ps1:801"]
generated: true
---

**Область проверки:** Безопасность  
**Статус:** WARN  
**Строка отчёта:** `Tamper Protection`

## Что это значит

Защита от подделки Defender выключена, и программы с правами администратора могут менять его настройки. Она может остаться выключенной после установки, для которой выключали Безопасность Windows.

## Что делать

Безопасность Windows > Защита от вирусов и угроз > Управление настройками: включите (или выполните: start windowsdefender://threatsettings).

## Ожидается

`on`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 801. Страница создана скриптом `tools/gen-kb.py`.
