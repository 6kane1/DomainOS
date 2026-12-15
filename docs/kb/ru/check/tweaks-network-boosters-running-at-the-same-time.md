---
id: "tweaks-network-boosters-running-at-the-same-time"
title: "Одновременно работают несколько сетевых ускорителей"
section: "check"
area: "third-party-tweaks"
order: 720
summary: "Одновременно работают две или больше программы из ExitLag, GearUP Booster, NoPing, WTFast, LagoFast и Mudfish (найдены по службам или процессам)."
sources: ["playbook/Executables/Check-DomainOS.ps1:893"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `Network boosters running at the same time`

## Что это значит

Одновременно работают две или больше программы из ExitLag, GearUP Booster, NoPing, WTFast, LagoFast и Mudfish (найдены по службам или процессам). Каждая перехватывает сеть своим драйвером и выбирает свой маршрут: две сразу могут мешать друг другу.

## Что делать

Оставьте одну, другую закройте и уберите из автозапуска.

## Ожидается

`one at most`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 893. Страница создана скриптом `tools/gen-kb.py`.
