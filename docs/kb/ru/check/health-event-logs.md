---
id: "health-event-logs"
title: "Журналы событий не читаются"
section: "check"
area: "windows-health"
order: 940
summary: "Чтение критических событий и ошибок за 24 часа из журналов System и Application не удалось, поэтому список недавних ошибок не показан."
sources: ["playbook/Executables/Check-DomainOS.ps1:1079"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN  
**Строка отчёта:** `Event logs`

## Что это значит

Чтение критических событий и ошибок за 24 часа из журналов System и Application не удалось, поэтому список недавних ошибок не показан.

## Что делать

Запустите проверку снова от администратора; если не ушло, убедитесь, что служба журнала событий Windows (EventLog) работает.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1079. Страница создана скриптом `tools/gen-kb.py`.
