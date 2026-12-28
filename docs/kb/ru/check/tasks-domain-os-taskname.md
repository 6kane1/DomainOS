---
id: "tasks-domain-os-taskname"
title: "Задача Domain OS зарегистрирована неправильно"
section: "check"
area: "domain-os-scheduled-tasks"
order: 340
summary: "У каждой задачи в \\Domain OS\\ фиксированный вид."
sources: ["playbook/Executables/Check-DomainOS.ps1:638", "playbook/Executables/Check-DomainOS.ps1:652"]
generated: true
---

**Область проверки:** Задачи Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `\Domain OS\<TaskName>`

## Что это значит

У каждой задачи в \Domain OS\ фиксированный вид. Weekly upkeep и Keep after updates должны работать от SYSTEM (это нужно для дефрагментации, очистки хранилища компонентов, проверки Defender и переопределений функций в HKLM). Задачи одноразовых страниц должны работать для группы Users с обычными правами (Limited) через conhost --headless. В поле found указано, что именно отличается.

## Что делать

Задача SYSTEM: установите Domain OS снова через Domain OS Setup, установка зарегистрирует эту задачу заново. Задачи страниц: установите Domain OS снова через Domain OS Setup, установка зарегистрирует их заново.

## Ожидается

`SYSTEM (by design)`, `Users, normal rights, conhost --headless`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 638, 652. Страница создана скриптом `tools/gen-kb.py`.
