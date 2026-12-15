---
id: "install-event-logs"
title: "Журналы событий не читаются"
section: "check"
area: "installed-version-and-logs"
order: 490
summary: "Чтение журналов Application и System на ошибки программ Domain OS не удалось (ошибка в поле found), эта часть не проверена."
sources: ["playbook/Executables/Check-DomainOS.ps1:747"]
generated: true
---

**Область проверки:** Версия и журналы  
**Статус:** WARN  
**Строка отчёта:** `Event logs`

## Что это значит

Чтение журналов Application и System на ошибки программ Domain OS не удалось (ошибка в поле found), эта часть не проверена.

## Что делать

Запустите проверку снова от администратора; если не ушло, убедитесь, что служба журнала событий Windows (EventLog) работает.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 747. Страница создана скриптом `tools/gen-kb.py`.
