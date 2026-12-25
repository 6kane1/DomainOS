---
id: "health-shutdown-history"
title: "История выключений не читается"
section: "check"
area: "windows-health"
order: 930
summary: "Чтение журнала System на синие экраны и неожиданные выключения не удалось (ошибка в поле found), эта часть не проверена."
sources: ["playbook/Executables/Check-DomainOS.ps1:1066"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN  
**Строка отчёта:** `Shutdown history`

## Что это значит

Чтение журнала System на синие экраны и неожиданные выключения не удалось (ошибка в поле found), эта часть не проверена.

## Что делать

Запустите проверку снова от администратора; если не ушло, убедитесь, что служба журнала событий Windows (EventLog) работает.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1066. Страница создана скриптом `tools/gen-kb.py`.
