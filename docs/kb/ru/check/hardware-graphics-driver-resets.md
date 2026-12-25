---
id: "hardware-graphics-driver-resets"
title: "События драйвера видеокарты не читаются"
section: "check"
area: "hardware-and-stability"
order: 1060
summary: "Чтение журнала System на ошибки и сбросы драйвера видеокарты не удалось, эта часть не проверена."
sources: ["playbook/Executables/Check-DomainOS.ps1:1247"]
generated: true
---

**Область проверки:** Железо и стабильность  
**Статус:** WARN  
**Строка отчёта:** `Graphics driver resets`

## Что это значит

Чтение журнала System на ошибки и сбросы драйвера видеокарты не удалось, эта часть не проверена.

## Что делать

Запустите проверку снова от администратора.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1247. Страница создана скриптом `tools/gen-kb.py`.
