---
id: "security-microsoft-defender-real-time-protection"
title: "Защита Defender в реальном времени выключена"
section: "check"
area: "security"
order: 520
summary: "Другого включённого антивируса нет, а Defender сообщает, что антивирус или защита в реальном времени выключены."
sources: ["playbook/Executables/Check-DomainOS.ps1:800"]
generated: true
---

**Область проверки:** Безопасность  
**Статус:** FAIL  
**Строка отчёта:** `Microsoft Defender real-time protection`

## Что это значит

Другого включённого антивируса нет, а Defender сообщает, что антивирус или защита в реальном времени выключены. Domain OS оставляет Defender и не выключает его; Domain OS Setup ставит при включённом. До 2.5.11 установка через AME Wizard просила выключить его на время установки, поэтому на ПК, установленном тогда, он может быть всё ещё выключен.

## Что делать

Domain OS оставляет Defender: его выключали только на время установки. Безопасность Windows > Защита от вирусов и угроз > Управление настройками: включите (или выполните: start windowsdefender://threatsettings).

## Ожидается

`on`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 800. Страница создана скриптом `tools/gen-kb.py`.
