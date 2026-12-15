---
id: "tasks-weekly-upkeep-last-run"
title: "Weekly upkeep не запускалась 30 дней"
section: "check"
area: "domain-os-scheduled-tasks"
order: 360
summary: "Weekly upkeep (TRIM, очистка хранилища компонентов) должна была запускаться за последние 30 дней."
sources: ["playbook/Executables/Check-DomainOS.ps1:661", "playbook/Executables/Check-DomainOS.ps1:666"]
generated: true
---

**Область проверки:** Задачи Domain OS  
**Статус:** WARN  
**Строка отчёта:** `Weekly upkeep: last run`

## Что это значит

Weekly upkeep (TRIM, очистка хранилища компонентов) должна была запускаться за последние 30 дней. WARN: время последнего запуска не читается, или задача не запускалась 30 дней (или ни разу, если ей больше 30 дней).

## Что делать

Она запускается по воскресеньям или позже, когда ПК 10 минут простаивает. Запустите её один раз: Планировщик заданий > Domain OS > Weekly upkeep > Выполнить, и не трогайте ПК.

## Ожидается

`within 30 days`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 661, 666. Страница создана скриптом `tools/gen-kb.py`.
