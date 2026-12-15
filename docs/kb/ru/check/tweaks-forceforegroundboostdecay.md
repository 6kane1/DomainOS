---
id: "tweaks-forceforegroundboostdecay"
title: "Задан ForceForegroundBoostDecay"
section: "check"
area: "third-party-tweaks"
order: 550
summary: "ForceForegroundBoostDecay в HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\kernel не равен 0."
sources: ["playbook/Executables/Check-DomainOS.ps1:814"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `ForceForegroundBoostDecay`

## Что это значит

ForceForegroundBoostDecay в HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel не равен 0. Тогда окно на переднем плане, в том числе игра, теряет постоянное повышение приоритета на +2. Сам Domain OS это значение не задаёт: его записала другая программа или старый твик.

## Что делать

Игра на переднем плане теряет постоянное повышение приоритета +2. Вернуть: reg delete "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel" /v ForceForegroundBoostDecay /f

## Ожидается

`0 or missing`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 814. Страница создана скриптом `tools/gen-kb.py`.
