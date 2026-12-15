---
id: "tweaks-memory-cleaners"
title: "Найден очиститель памяти"
section: "check"
area: "third-party-tweaks"
order: 710
summary: "Найден работающий очиститель памяти (Intelligent standby list cleaner / ISLC, memreduct) или задача планировщика, которая запускает EmptyStandbyList, ISLC или memreduct."
sources: ["playbook/Executables/Check-DomainOS.ps1:884"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `Memory cleaners`

## Что это значит

Найден работающий очиститель памяти (Intelligent standby list cleaner / ISLC, memreduct) или задача планировщика, которая запускает EmptyStandbyList, ISLC или memreduct. Очистка резервного списка выбрасывает файловый кэш (игра снова читает данные с диска), а очистка рабочих наборов урезает память работающей игры.

## Что делать

Удалите их или выключите в них автоочистку.

## Ожидается

`none`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 884. Страница создана скриптом `tools/gen-kb.py`.
