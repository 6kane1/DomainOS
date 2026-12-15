---
id: "tweaks-enablesuperfetch"
title: "Значение Superfetch неверно или выключено"
section: "check"
area: "third-party-tweaks"
order: 680
summary: "EnableSuperfetch в HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management\\PrefetchParameters равен 0 или больше 3."
sources: ["playbook/Executables/Check-DomainOS.ps1:870"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `EnableSuperfetch`

## Что это значит

EnableSuperfetch в HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters равен 0 или больше 3. 0 выключает Superfetch; при значении больше 3 ядро отвергает весь блок настроек предзагрузки. Сам Domain OS это значение не задаёт: его записала другая программа или старый твик.

## Что делать

Вернуть: reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters" /v EnableSuperfetch /t REG_DWORD /d 3 /f

## Ожидается

`3 or missing`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 870. Страница создана скриптом `tools/gen-kb.py`.
