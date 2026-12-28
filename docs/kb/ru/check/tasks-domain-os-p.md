---
id: "tasks-domain-os-p"
title: "Задача обслуживания отсутствует или отключена"
section: "check"
area: "domain-os-scheduled-tasks"
order: 350
summary: "Установка создала задачу Weekly upkeep или Keep after updates (её метка upkeep.flag / keep.flag лежит в Undo), но задачи нет или она отключена."
sources: ["playbook/Executables/Check-DomainOS.ps1:662", "playbook/Executables/Check-DomainOS.ps1:663"]
generated: true
---

**Область проверки:** Задачи Domain OS  
**Статус:** WARN  
**Строка отчёта:** `\Domain OS\<p>`

## Что это значит

Установка создала задачу Weekly upkeep или Keep after updates (её метка upkeep.flag / keep.flag лежит в Undo), но задачи нет или она отключена. Weekly upkeep: автоматическое обслуживание выключено, поэтому диски не проходят TRIM и хранилище компонентов не чистится. Keep after updates: обновление Windows может снова включить Cross Device Resume.

## Что делать

Нет задачи: установите Domain OS снова через Domain OS Setup, установка создаст её заново. Отключена: включите её в Планировщике заданий > Domain OS.

## Ожидается

`there`, `enabled`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 662, 663. Страница создана скриптом `tools/gen-kb.py`.
