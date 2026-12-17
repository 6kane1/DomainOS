---
id: "tweaks-boot-timer-tweaks-bcdedit"
title: "Твики таймера в bcdedit"
section: "check"
area: "third-party-tweaks"
order: 760
summary: "bcdedit /enum {current} показывает один или несколько параметров useplatformclock, useplatformtick, disabledynamictick, tscsyncpolicy."
sources: ["playbook/Executables/Check-DomainOS.ps1:915"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `Boot timer tweaks (bcdedit)`

## Что это значит

bcdedit /enum {current} показывает один или несколько параметров useplatformclock, useplatformtick, disabledynamictick, tscsyncpolicy. useplatformclock заставляет использовать медленный таймер HPET (около 1 мкс на чтение вместо десятков нс); остальные меняют то, как Windows использует таймеры.

## Что делать

Вернуть (от администратора): bcdedit /deletevalue <имя> для каждого значения из строки (например bcdedit /deletevalue useplatformclock), затем перезагрузка

## Ожидается

`none`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 915. Страница создана скриптом `tools/gen-kb.py`.
