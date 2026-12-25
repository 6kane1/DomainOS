---
id: "hardware-diagnostic-policy-service-dps"
title: "Служба политики диагностики выключена"
section: "check"
area: "hardware-and-stability"
order: 1010
summary: "Windows записывает аппаратные ошибки (WHEA-Logger) в журнал System через модуль службы политики диагностики (DPS)."
sources: ["playbook/Executables/Check-DomainOS.ps1:1214"]
generated: true
---

**Область проверки:** Железо и стабильность  
**Статус:** WARN  
**Строка отчёта:** `Diagnostic Policy Service (DPS)`

## Что это значит

Windows записывает аппаратные ошибки (WHEA-Logger) в журнал System через модуль службы политики диагностики (DPS). Пока служба выключена, новые ошибки не записываются, и пустой журнал ничего не говорит о железе. Domain OS эту службу не меняет. Даже при работающей службе пустой журнал не доказывает, что Curve Optimizer или настройки памяти стабильны: неверный результат не всегда вызывает ошибку.

## Что делать

От администратора: sc config DPS start= auto, затем перезагрузка.

## Ожидается

`Running`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1214. Страница создана скриптом `tools/gen-kb.py`.
