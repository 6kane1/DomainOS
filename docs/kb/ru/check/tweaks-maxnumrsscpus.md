---
id: "tweaks-maxnumrsscpus"
title: "RSS ограничен одним ядром"
section: "check"
area: "third-party-tweaks"
order: 730
summary: "MaxNumRssCpus в HKLM\\SYSTEM\\CurrentControlSet\\Services\\Ndis\\Parameters меньше 2: вся обработка приёма сети идёт на одном ядре."
sources: ["playbook/Executables/Check-DomainOS.ps1:907"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `MaxNumRssCpus`

## Что это значит

MaxNumRssCpus в HKLM\SYSTEM\CurrentControlSet\Services\Ndis\Parameters меньше 2: вся обработка приёма сети идёт на одном ядре. Сам Domain OS это значение не задаёт: его записала другая программа или старый твик.

## Что делать

Вернуть: reg delete "HKLM\SYSTEM\CurrentControlSet\Services\Ndis\Parameters" /v MaxNumRssCpus /f, затем перезагрузка

## Ожидается

`2 or more, or missing`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 907. Страница создана скриптом `tools/gen-kb.py`.
