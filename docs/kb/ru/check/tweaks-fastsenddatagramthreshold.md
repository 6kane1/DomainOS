---
id: "tweaks-fastsenddatagramthreshold"
title: "FastSendDatagramThreshold слишком мал"
section: "check"
area: "third-party-tweaks"
order: 740
summary: "FastSendDatagramThreshold в HKLM\\SYSTEM\\CurrentControlSet\\Services\\AFD\\Parameters меньше 1500 (без значения на этой Windows действует 65536)."
sources: ["playbook/Executables/Check-DomainOS.ps1:908"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `FastSendDatagramThreshold`

## Что это значит

FastSendDatagramThreshold в HKLM\SYSTEM\CurrentControlSet\Services\AFD\Parameters меньше 1500 (без значения на этой Windows действует 65536). Игровые пакеты больше этого порога идут медленным путём отправки. Сам Domain OS это значение не задаёт: его записала другая программа или старый твик.

## Что делать

Вернуть: reg delete "HKLM\SYSTEM\CurrentControlSet\Services\AFD\Parameters" /v FastSendDatagramThreshold /f, затем перезагрузка

## Ожидается

`missing (65536 on this Windows)`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 908. Страница создана скриптом `tools/gen-kb.py`.
