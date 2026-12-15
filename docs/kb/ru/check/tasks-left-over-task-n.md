---
id: "tasks-left-over-task-n"
title: "Оставшаяся одноразовая задача"
section: "check"
area: "domain-os-scheduled-tasks"
order: 380
summary: "В корне Планировщика заданий осталась одноразовая вспомогательная задача: Domain OS Undo (SYSTEM, one-shot), Domain OS start Explorer или Domain OS Start pins cleanup."
sources: ["playbook/Executables/Check-DomainOS.ps1:677"]
generated: true
---

**Область проверки:** Задачи Domain OS  
**Статус:** WARN  
**Строка отчёта:** `left-over task \<n>`

## Что это значит

В корне Планировщика заданий осталась одноразовая вспомогательная задача: Domain OS Undo (SYSTEM, one-shot), Domain OS start Explorer или Domain OS Start pins cleanup. Каждая должна удалять себя после единственного запуска.

## Что делать

Это одноразовая задача, которая должна была удалить себя сама: удалите её в Планировщике заданий.

## Ожидается

`not there`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 677. Страница создана скриптом `tools/gen-kb.py`.
