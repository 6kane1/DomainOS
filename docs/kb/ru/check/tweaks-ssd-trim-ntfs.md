---
id: "tweaks-ssd-trim-ntfs"
title: "TRIM для SSD выключен"
section: "check"
area: "third-party-tweaks"
order: 770
summary: "fsutil behavior query DisableDeleteNotify показывает NTFS DisableDeleteNotify = 1: TRIM выключен."
sources: ["playbook/Executables/Check-DomainOS.ps1:918"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `SSD TRIM (NTFS)`

## Что это значит

fsutil behavior query DisableDeleteNotify показывает NTFS DisableDeleteNotify = 1: TRIM выключен. Без TRIM SSD со временем замедляется, а еженедельный retrim ничего не делает.

## Что делать

Вернуть (от администратора): fsutil behavior set DisableDeleteNotify NTFS 0

## Ожидается

`on (DisableDeleteNotify = 0)`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 918. Страница создана скриптом `tools/gen-kb.py`.
