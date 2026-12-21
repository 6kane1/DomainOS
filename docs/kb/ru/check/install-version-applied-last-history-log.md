---
id: "install-version-applied-last-history-log"
title: "Установленная версия отличается от версии проверки"
section: "check"
area: "installed-version-and-logs"
order: 410
summary: "history.log хранит версию, применённую последней; у проверки своя версия expected.json."
sources: ["playbook/Executables/Check-DomainOS.ps1:704"]
generated: true
---

**Область проверки:** Версия и журналы  
**Статус:** WARN  
**Строка отчёта:** `Version applied last (history.log)`

## Что это значит

history.log хранит версию, применённую последней; у проверки своя версия expected.json. Они различаются, поэтому проверка сравнивает ПК с изменениями другой версии, и часть результатов может не подходить.

## Что делать

Проверка и применённый плейбук разных версий: примените новейший плейбук снова.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 704. Страница создана скриптом `tools/gen-kb.py`.
