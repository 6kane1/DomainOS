---
id: "health-device-with-a-problem-name"
title: "Устройство с ошибкой"
section: "check"
area: "windows-health"
order: 810
summary: "Диспетчер устройств сообщает код ошибки для названного устройства (код в поле found)."
sources: ["playbook/Executables/Check-DomainOS.ps1:1096"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN  
**Строка отчёта:** `Device with a problem: <name>`

## Что это значит

Диспетчер устройств сообщает код ошибки для названного устройства (код в поле found). Коды 22 (отключено) и 45 (не подключено) показываются только как INFO; для 28 своя строка.

## Что делать

Причину показывает Диспетчер устройств; обычно помогает переустановка драйвера производителя.

## Ожидается

`code 0`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1096. Страница создана скриптом `tools/gen-kb.py`.
