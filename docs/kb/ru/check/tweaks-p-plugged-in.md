---
id: "tweaks-p-plugged-in"
title: "Изменена настройка питания процессора (от сети)"
section: "check"
area: "third-party-tweaks"
order: 640
summary: "Проверка читает значения активной схемы питания при работе от сети (AC) через powercfg /qh."
sources: ["playbook/Executables/Check-DomainOS.ps1:857"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `<p> (plugged in)`

## Что это значит

Проверка читает значения активной схемы питания при работе от сети (AC) через powercfg /qh. Режим ускорения процессора (PERFBOOSTMODE) должен быть 1 или 2: на AMD любое другое значение выключает буст процессора аппаратно (amdppm.sys). Запрет простоя процессора (IDLEDISABLE) должен быть 0: иначе ядра никогда не засыпают, и для буста на ядрах игры остаётся меньше запаса по мощности и нагреву.

## Что делать

Режим ускорения процессора: вернуть: powercfg /setacvalueindex scheme_current sub_processor PERFBOOSTMODE 2; powercfg /setactive scheme_current. Запрет простоя: вернуть: powercfg /setacvalueindex scheme_current sub_processor IDLEDISABLE 0; powercfg /setactive scheme_current

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 857. Страница создана скриптом `tools/gen-kb.py`.
