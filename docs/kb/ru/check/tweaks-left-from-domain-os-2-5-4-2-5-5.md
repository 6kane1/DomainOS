---
id: "tweaks-left-from-domain-os-2-5-4-2-5-5"
title: "Порог длинных DPC остался от Domain OS 2.5.4/2.5.5"
section: "check"
area: "third-party-tweaks"
order: 560
summary: "LongDpcRuntimeThreshold = 50 или LongDpcQueueThreshold = 2 в HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\kernel."
sources: ["playbook/Executables/Check-DomainOS.ps1:821"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `<p>`

## Что это значит

LongDpcRuntimeThreshold = 50 или LongDpcQueueThreshold = 2 в HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel. Эти значения записывал Domain OS 2.5.4-2.5.5; измеримого эффекта у них не было, в 2.5.6 их убрали. Установка удаляет их, пока в них именно эти числа.

## Что делать

Осталось от Domain OS 2.5.4/2.5.5 (измеримого эффекта нет, убрано в 2.5.6). Вернуть: reg delete "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel" /v <имя> /f (LongDpcRuntimeThreshold или LongDpcQueueThreshold, как в строке), затем перезагрузка. Применение текущего плейбука тоже их удаляет.

## Ожидается

`missing`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 821. Страница создана скриптом `tools/gen-kb.py`.
