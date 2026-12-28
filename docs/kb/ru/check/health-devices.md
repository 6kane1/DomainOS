---
id: "health-devices"
title: "Список устройств не читается"
section: "check"
area: "windows-health"
order: 820
summary: "Список устройств с ошибками (Win32_PnPEntity, ConfigManagerErrorCode не 0) не прочитался за 60 секунд или с ошибкой, поэтому устройства не проверены."
sources: ["playbook/Executables/Check-DomainOS.ps1:1099"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN  
**Строка отчёта:** `Devices`

## Что это значит

Список устройств с ошибками (Win32_PnPEntity, ConfigManagerErrorCode не 0) не прочитался за 60 секунд или с ошибкой, поэтому устройства не проверены.

## Что делать

Запустите проверку снова; если не ушло, убедитесь, что служба «Инструментарий управления Windows» (Winmgmt) работает.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1099. Страница создана скриптом `tools/gen-kb.py`.
