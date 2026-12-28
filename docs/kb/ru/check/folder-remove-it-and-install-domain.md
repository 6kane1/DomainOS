---
id: "folder-remove-it-and-install-domain"
title: "Папка данных является ссылкой или файлом"
section: "check"
area: "domain-os-data-folder"
order: 180
summary: "%ProgramData%\\Domain OS должна быть обычной папкой."
sources: ["playbook/Executables/Check-DomainOS.ps1:514"]
generated: true
---

**Область проверки:** Папка данных Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `<d>`

## Что это значит

%ProgramData%\Domain OS должна быть обычной папкой. Здесь это файл или точка повторного анализа (символическая ссылка или junction), которая может перенаправить запись и чтение Domain OS в другое место, поэтому ей не доверяют.

## Что делать

Удалите её и установите Domain OS снова через Domain OS Setup.

## Ожидается

`a folder`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 514. Страница создана скриптом `tools/gen-kb.py`.
