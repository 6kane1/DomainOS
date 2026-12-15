---
id: "health-disks"
title: "Диски не читаются"
section: "check"
area: "windows-health"
order: 870
summary: "Get-PhysicalDisk и счётчики надёжности не прочитались за 90 секунд или с ошибкой, поэтому состояние дисков не проверено."
sources: ["playbook/Executables/Check-DomainOS.ps1:1016"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN  
**Строка отчёта:** `Disks`

## Что это значит

Get-PhysicalDisk и счётчики надёжности не прочитались за 90 секунд или с ошибкой, поэтому состояние дисков не проверено.

## Что делать

Запустите проверку снова; если не ушло, проверьте диски программой их производителя.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1016. Страница создана скриптом `tools/gen-kb.py`.
