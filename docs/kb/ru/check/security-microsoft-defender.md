---
id: "security-microsoft-defender"
title: "Состояние Microsoft Defender не читается"
section: "check"
area: "security"
order: 510
summary: "Другой антивирус в Центре безопасности не зарегистрирован или выключен, а Get-MpComputerStatus не отвечает: служба Defender не работает."
sources: ["playbook/Executables/Check-DomainOS.ps1:794"]
generated: true
---

**Область проверки:** Безопасность  
**Статус:** FAIL  
**Строка отчёта:** `Microsoft Defender`

## Что это значит

Другой антивирус в Центре безопасности не зарегистрирован или выключен, а Get-MpComputerStatus не отвечает: служба Defender не работает. Тогда на ПК нет работающего антивируса.

## Что делать

Безопасность Windows > Защита от вирусов и угроз > Управление настройками: включите (или выполните: start windowsdefender://threatsettings).

## Ожидается

`on`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 794. Страница создана скриптом `tools/gen-kb.py`.
