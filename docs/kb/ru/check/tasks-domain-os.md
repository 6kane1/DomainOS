---
id: "tasks-domain-os"
title: "Задачи Domain OS не читаются"
section: "check"
area: "domain-os-scheduled-tasks"
order: 330
summary: "Проверка читает задачи папки \\Domain OS\\ через Get-ScheduledTask."
sources: ["playbook/Executables/Check-DomainOS.ps1:621"]
generated: true
---

**Область проверки:** Задачи Domain OS  
**Статус:** WARN  
**Строка отчёта:** `\Domain OS\`

## Что это значит

Проверка читает задачи папки \Domain OS\ через Get-ScheduledTask. Это не удалось с ошибкой, отличной от «не найдено» (она в поле found), поэтому эти задачи и проверки обслуживания пропущены.

## Что делать

Запустите проверку снова от администратора. Если не ушло, убедитесь, что служба планировщика заданий (Schedule) работает.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 621. Страница создана скриптом `tools/gen-kb.py`.
