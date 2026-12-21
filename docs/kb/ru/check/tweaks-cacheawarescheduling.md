---
id: "tweaks-cacheawarescheduling"
title: "В CacheAwareScheduling стоит бит 0x10"
section: "check"
area: "third-party-tweaks"
order: 590
summary: "CacheAwareScheduling в HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\kernel задан с битом 0x10 (по умолчанию значения нет, внутри это 0x2F)."
sources: ["playbook/Executables/Check-DomainOS.ps1:830"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `CacheAwareScheduling`

## Что это значит

CacheAwareScheduling в HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel задан с битом 0x10 (по умолчанию значения нет, внутри это 0x2F). Бит 0x10 заставляет Windows опустошать память программы (рабочий набор) при смене её процессоров. Сам Domain OS это значение не задаёт: его записала другая программа или старый твик.

## Что делать

Вернуть: reg delete "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel" /v CacheAwareScheduling /f, затем перезагрузка

## Ожидается

`missing (0x2F)`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 830. Страница создана скриптом `tools/gen-kb.py`.
