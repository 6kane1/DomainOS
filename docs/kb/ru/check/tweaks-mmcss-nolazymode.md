---
id: "tweaks-mmcss-nolazymode"
title: "Задан MMCSS NoLazyMode"
section: "check"
area: "third-party-tweaks"
order: 540
summary: "NoLazyMode в HKLM\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Multimedia\\SystemProfile не равен 0."
sources: ["playbook/Executables/Check-DomainOS.ps1:812"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `MMCSS NoLazyMode`

## Что это значит

NoLazyMode в HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile не равен 0. С ним MMCSS перестаёт замечать голодающие потоки и каждый период опускает свои потоки до приоритета 1-7. Сам Domain OS это значение не задаёт: его записала другая программа или старый твик.

## Что делать

Вредно: MMCSS перестаёт замечать голодающие потоки и каждый период опускает свои потоки до приоритета 1-7. Вернуть: reg delete "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" /v NoLazyMode /f

## Ожидается

`0 or missing`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 812. Страница создана скриптом `tools/gen-kb.py`.
