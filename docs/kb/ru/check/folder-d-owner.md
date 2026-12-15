---
id: "folder-d-owner"
title: "У папки данных недоверенный владелец"
section: "check"
area: "domain-os-data-folder"
order: 190
summary: "Владельцем %ProgramData%\\Domain OS должны быть SYSTEM, Administrators или TrustedInstaller."
sources: ["playbook/Executables/Check-DomainOS.ps1:515"]
generated: true
---

**Область проверки:** Папка данных Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `<d> owner`

## Что это значит

Владельцем %ProgramData%\Domain OS должны быть SYSTEM, Administrators или TrustedInstaller. Другой владелец может менять права папки и её содержимое, и тогда откат и проверка получат файлы, записанные не Domain OS.

## Что делать

Установите Domain OS снова через Domain OS Setup (`DomainOS-Setup.exe --silent` ставит заново с опциями этого ПК) (установка чинит папку) или выполните откат (Domain OS Setup, раздел «Откат»): откат делает то же самое.

## Ожидается

`SYSTEM, Administrators or TrustedInstaller`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 515. Страница создана скриптом `tools/gen-kb.py`.
