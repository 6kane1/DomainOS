---
id: "health-device-without-a-driver-name"
title: "Устройство без драйвера"
section: "check"
area: "windows-health"
order: 800
summary: "Диспетчер устройств сообщает для названного устройства код 28: драйвер для него не установлен."
sources: ["playbook/Executables/Check-DomainOS.ps1:1083"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN  
**Строка отчёта:** `Device without a driver: <name>`

## Что это значит

Диспетчер устройств сообщает для названного устройства код 28: драйвер для него не установлен.

## Что делать

Установите драйвер с сайта производителя устройства или материнской платы (см. руководство по драйверам).

## Ожидается

`a driver`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1083. Страница создана скриптом `tools/gen-kb.py`.
