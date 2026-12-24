---
id: "health-blue-screens-7-days"
title: "Синие экраны за 7 дней"
section: "check"
area: "windows-health"
order: 910
summary: "В журнале System за последние 7 дней есть синие экраны: событие 1001 источника BugCheck или Kernel-Power 41 с кодом остановки не 0."
sources: ["playbook/Executables/Check-DomainOS.ps1:1062"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** FAIL  
**Строка отчёта:** `Blue screens (7 days)`

## Что это значит

В журнале System за последние 7 дней есть синие экраны: событие 1001 источника BugCheck или Kernel-Power 41 с кодом остановки не 0. Показано до пяти с временем, кодом остановки и его названием.

## Что делать

Обычная причина: драйвер, разгон, андервольт или профиль памяти (XMP/EXPO).

## Ожидается

`none`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1062. Страница создана скриптом `tools/gen-kb.py`.
