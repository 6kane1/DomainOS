---
id: "health-free-space"
title: "Свободное место не читается"
section: "check"
area: "windows-health"
order: 900
summary: "Win32_LogicalDisk для системного диска не прочитался, поэтому свободное место не проверено."
sources: ["playbook/Executables/Check-DomainOS.ps1:1038"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN  
**Строка отчёта:** `Free space`

## Что это значит

Win32_LogicalDisk для системного диска не прочитался, поэтому свободное место не проверено.

## Что делать

Запустите проверку снова; если не ушло, убедитесь, что служба «Инструментарий управления Windows» (Winmgmt) работает.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1038. Страница создана скриптом `tools/gen-kb.py`.
