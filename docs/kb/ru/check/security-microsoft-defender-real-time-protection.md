---
id: "security-microsoft-defender-real-time-protection"
title: "Защита Defender в реальном времени выключена"
section: "check"
area: "security"
order: 520
summary: "Другого включённого антивируса нет, а Defender сообщает, что антивирус или защита в реальном времени выключены."
sources: ["playbook/Executables/Check-DomainOS.ps1:796"]
generated: true
---

**Область проверки:** Безопасность  
**Статус:** FAIL  
**Строка отчёта:** `Microsoft Defender real-time protection`

## Что это значит

Другого включённого антивируса нет, а Defender сообщает, что антивирус или защита в реальном времени выключены. Domain OS оставляет Defender; его выключают только на время установки (этого просит AME Wizard), потом он должен быть снова включён.

## Что делать

Domain OS оставляет Defender: его выключали только на время установки. Безопасность Windows > Защита от вирусов и угроз > Управление настройками: включите (или выполните: start windowsdefender://threatsettings).

## Ожидается

`on`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 796. Страница создана скриптом `tools/gen-kb.py`.
