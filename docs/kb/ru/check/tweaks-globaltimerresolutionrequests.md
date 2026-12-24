---
id: "tweaks-globaltimerresolutionrequests"
title: "Глобальные запросы разрешения таймера включены"
section: "check"
area: "third-party-tweaks"
order: 600
summary: "GlobalTimerResolutionRequests = 1 в HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\kernel."
sources: ["playbook/Executables/Check-DomainOS.ps1:835"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `GlobalTimerResolutionRequests`

## Что это значит

GlobalTimerResolutionRequests = 1 в HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel. Запрос таймера одной программы тогда действует на весь ПК: больше пробуждений, измеримого выигрыша нет (игры сами запрашивают нужный им таймер). Сам Domain OS это значение не задаёт: его записала другая программа или старый твик.

## Что делать

Вернуть: reg delete "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel" /v GlobalTimerResolutionRequests /f, затем перезагрузка

## Ожидается

`missing`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 835. Страница создана скриптом `tools/gen-kb.py`.
