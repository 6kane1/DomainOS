---
id: "tweaks-enablepercpuclocktickscheduling"
title: "Тик таймера по процессорам выключен"
section: "check"
area: "third-party-tweaks"
order: 580
summary: "EnablePerCpuClockTickScheduling = 2 в HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\kernel."
sources: ["playbook/Executables/Check-DomainOS.ps1:825"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `EnablePerCpuClockTickScheduling`

## Что это значит

EnablePerCpuClockTickScheduling = 2 в HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel. Это выключает тик таймера по отдельным процессорам: больше прерываний таймера на ядрах игры. Сам Domain OS это значение не задаёт: его записала другая программа или старый твик.

## Что делать

Вернуть: reg delete "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel" /v EnablePerCpuClockTickScheduling /f, затем перезагрузка

## Ожидается

`0, 1 or missing`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 825. Страница создана скриптом `tools/gen-kb.py`.
