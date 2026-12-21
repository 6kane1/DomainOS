---
id: "tweaks-memory-compression"
title: "Сжатие памяти выключено"
section: "check"
area: "third-party-tweaks"
order: 660
summary: "Get-MMAgent сообщает, что MemoryCompression выключено."
sources: ["playbook/Executables/Check-DomainOS.ps1:868"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `Memory compression`

## Что это значит

Get-MMAgent сообщает, что MemoryCompression выключено. Сжатые страницы гораздо дешевле файла подкачки на диске, поэтому без сжатия Windows раньше выгружает память на диск.

## Что делать

Сжатые страницы гораздо дешевле файла подкачки на диске. Вернуть (PowerShell от администратора): Enable-MMAgent -MemoryCompression, затем перезагрузка

## Ожидается

`on`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 868. Страница создана скриптом `tools/gen-kb.py`.
