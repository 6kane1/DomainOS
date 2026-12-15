---
id: "health-free-space-on-systemdrive"
title: "Мало места на системном диске"
section: "check"
area: "windows-health"
order: 890
summary: "FAIL: на системном диске свободно меньше 5 ГБ."
sources: ["playbook/Executables/Check-DomainOS.ps1:1038", "playbook/Executables/Check-DomainOS.ps1:1039"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN/FAIL  
**Строка отчёта:** `Free space on <SystemDrive>`

## Что это значит

FAIL: на системном диске свободно меньше 5 ГБ. WARN: свободно меньше 20 ГБ или меньше 10 %.

## Что делать

FAIL: обновлениям Windows и играм нужно место: очистите Корзину, запустите Очистку диска, перенесите или удалите игры. WARN: освободите место: Параметры > Система > Память.

## Ожидается

`at least 20 GB`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1038, 1039. Страница создана скриптом `tools/gen-kb.py`.
