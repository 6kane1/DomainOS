---
id: "hardware-hardware-accelerated-gpu-scheduling-name"
title: "Аппаратное планирование GPU поддерживается, но выключено"
section: "check"
area: "hardware-and-stability"
order: 1060
summary: "Проверка спрашивает сам драйвер видеокарты (D3DKMTQueryAdapterInfo), поддерживается ли и используется ли аппаратное планирование GPU."
sources: ["playbook/Executables/Check-DomainOS.ps1:1270"]
generated: true
---

**Область проверки:** Железо и стабильность  
**Статус:** WARN  
**Строка отчёта:** `Hardware-accelerated GPU scheduling: <name>`

## Что это значит

Проверка спрашивает сам драйвер видеокарты (D3DKMTQueryAdapterInfo), поддерживается ли и используется ли аппаратное планирование GPU. Domain OS запрашивает его значением HwSchMode = 2 в HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers; здесь карта его поддерживает, но ни один адаптер его не использует.

## Что делать

Domain OS его запрашивает (HwSchMode = 2), включается оно после перезагрузки. Если и после неё выключено: Параметры > Система > Дисплей > Графика > Дополнительные параметры графики, включите и перезагрузите; старый драйвер видеокарты тоже может его не принять.

## Ожидается

`on`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1270. Страница создана скриптом `tools/gen-kb.py`.
