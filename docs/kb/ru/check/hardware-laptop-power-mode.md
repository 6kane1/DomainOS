---
id: "hardware-laptop-power-mode"
title: "Ноутбук в режиме энергосбережения"
section: "check"
area: "hardware-and-stability"
order: 1090
summary: "Проверяется только при наличии батареи."
sources: ["playbook/Executables/Check-DomainOS.ps1:1407"]
generated: true
---

**Область проверки:** Железо и стабильность  
**Статус:** WARN  
**Строка отчёта:** `Laptop power mode`

## Что это значит

Проверяется только при наличии батареи. Включена экономия энергии (режим экономии заряда, читается из Windows.System.Power.PowerManager) или режим питания Windows «Максимальная экономия энергии»: от сети (ActiveOverlayAcPowerScheme) или от батареи, когда ПК сейчас от неё работает (ActiveOverlayDcPowerScheme), оба в HKLM\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes. Режим питания учитывается только при активной схеме «Сбалансированная». Оба снижают частоты процессора и видеокарты. Работа от батареи прямо сейчас показывается отдельной строкой INFO.

## Что делать

Параметры > Система > Питание и батарея: режим питания «Максимальная производительность» (или «Сбалансированный») от сети, экономия энергии выключена, пока вы играете. Играйте от сети.

## Ожидается

`not power saving`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1407. Страница создана скриптом `tools/gen-kb.py`.
