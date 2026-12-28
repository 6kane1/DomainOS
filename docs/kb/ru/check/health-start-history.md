---
id: "health-start-history"
title: "История запусков не читается"
section: "check"
area: "windows-health"
order: 960
summary: "Чтение журнала System на последний запуск и сбои сна и быстрого запуска не удалось (ошибка в поле found), эта часть не проверена."
sources: ["playbook/Executables/Check-DomainOS.ps1:1199"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN  
**Строка отчёта:** `Start history`

## Что это значит

Чтение журнала System на последний запуск и сбои сна и быстрого запуска не удалось (ошибка в поле found), эта часть не проверена.

## Что делать

Запустите проверку снова от администратора; если не ушло, убедитесь, что служба журнала событий Windows (EventLog) работает.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1199. Страница создана скриптом `tools/gen-kb.py`.
