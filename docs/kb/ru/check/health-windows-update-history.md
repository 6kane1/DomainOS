---
id: "health-windows-update-history"
title: "История Центра обновления не читается"
section: "check"
area: "windows-health"
order: 860
summary: "COM-объект Microsoft.Update.AutoUpdate не ответил, поэтому даты последнего поиска и установки обновлений не проверены."
sources: ["playbook/Executables/Check-DomainOS.ps1:1006"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN  
**Строка отчёта:** `Windows Update history`

## Что это значит

COM-объект Microsoft.Update.AutoUpdate не ответил, поэтому даты последнего поиска и установки обновлений не проверены.

## Что делать

Запустите проверку снова; если не ушло, откройте Параметры > Центр обновления Windows и посмотрите, работает ли он.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1006. Страница создана скриптом `tools/gen-kb.py`.
