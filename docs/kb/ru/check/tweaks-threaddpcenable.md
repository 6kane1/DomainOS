---
id: "tweaks-threaddpcenable"
title: "Потоковые DPC выключены"
section: "check"
area: "third-party-tweaks"
order: 570
summary: "ThreadDpcEnable = 0 в HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\kernel."
sources: ["playbook/Executables/Check-DomainOS.ps1:826"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `ThreadDpcEnable`

## Что это значит

ThreadDpcEnable = 0 в HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel. Работа драйверов, которую Windows обычно может прерывать (потоковые DPC), тогда выполняется без перерыва поверх остановленного потока, в том числе потока игры. Сам Domain OS это значение не задаёт: его записала другая программа или старый твик.

## Что делать

Вернуть: reg delete "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel" /v ThreadDpcEnable /f, затем перезагрузка

## Ожидается

`1 or missing`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 826. Страница создана скриптом `tools/gen-kb.py`.
