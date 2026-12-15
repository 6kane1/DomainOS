---
id: "changes-task-path"
title: "Состояние задачи планировщика отличается"
section: "check"
area: "expected-changes"
order: 70
summary: "Плейбук удаляет, отключает или включает эту задачу планировщика, а она не в этом состоянии: осталась (ожидалось удаление), не Disabled (ожидалось отключение) или Disabled (ожидалось включение)."
sources: ["playbook/Executables/Check-DomainOS.ps1:407", "playbook/Executables/Check-DomainOS.ps1:411", "playbook/Executables/Check-DomainOS.ps1:416"]
generated: true
---

**Область проверки:** Изменения плейбука  
**Статус:** FAIL  
**Строка отчёта:** `task <path>`

## Что это значит

Плейбук удаляет, отключает или включает эту задачу планировщика, а она не в этом состоянии: осталась (ожидалось удаление), не Disabled (ожидалось отключение) или Disabled (ожидалось включение). Обновления Windows иногда создают или включают такие задачи снова.

## Что делать

Установите Domain OS снова через Domain OS Setup (`DomainOS-Setup.exe --silent` ставит заново с опциями этого ПК). Поправить одну задачу вручную: Планировщик заданий, путь из строки отчёта, привести в ожидаемое состояние.

## Ожидается

`removed`, `Disabled`, `enabled`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 407, 411, 416. Страница создана скриптом `tools/gen-kb.py`.
