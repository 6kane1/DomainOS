---
id: "install-event-providername-id-at-timecreated"
title: "Событие ошибки программы Domain OS"
section: "check"
area: "installed-version-and-logs"
order: 480
summary: "В журналах Application и System за последние 24 часа есть критическое событие или ошибка, у которой источник содержит «Domain» или в тексте упоминается DomainScheduler или Domain OS (например, падение Toolbox или ошиб..."
sources: ["playbook/Executables/Check-DomainOS.ps1:749"]
generated: true
---

**Область проверки:** Версия и журналы  
**Статус:** WARN  
**Строка отчёта:** `Event <ProviderName> <Id> at <TimeCreated>`

## Что это значит

В журналах Application и System за последние 24 часа есть критическое событие или ошибка, у которой источник содержит «Domain» или в тексте упоминается DomainScheduler или Domain OS (например, падение Toolbox или ошибка PowerShell в скрипте Domain OS). Показано до десяти событий с первой строкой текста.

## Что делать

Ошибка программы Domain OS: приложите этот отчёт, когда просите помощи (отчёт лежит на рабочем столе как `Domain OS check <дата>.txt`; добавьте `%ProgramData%\Domain OS\Logs\install.log`).

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 749. Страница создана скриптом `tools/gen-kb.py`.
