---
id: "hardware-memory"
title: "Сведения о памяти не читаются"
section: "check"
area: "hardware-and-stability"
order: 1050
summary: "Win32_PhysicalMemory не прочитался (ошибка в поле found), поэтому модули и скорость памяти не проверены."
sources: ["playbook/Executables/Check-DomainOS.ps1:1207"]
generated: true
---

**Область проверки:** Железо и стабильность  
**Статус:** WARN  
**Строка отчёта:** `Memory`

## Что это значит

Win32_PhysicalMemory не прочитался (ошибка в поле found), поэтому модули и скорость памяти не проверены.

## Что делать

Запустите проверку снова; если не ушло, убедитесь, что служба «Инструментарий управления Windows» (Winmgmt) работает.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1207. Страница создана скриптом `tools/gen-kb.py`.
