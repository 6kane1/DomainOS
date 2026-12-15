---
id: "folder-fullname-belongs-to-o"
title: "Файл в папке данных принадлежит чужой учётной записи"
section: "check"
area: "domain-os-data-folder"
order: 250
summary: "Названный файл или папка внутри %ProgramData%\\Domain OS принадлежит учётной записи, которая не является ни администратором, ни Windows (показан SID)."
sources: ["playbook/Executables/Check-DomainOS.ps1:537"]
generated: true
---

**Область проверки:** Папка данных Domain OS  
**Статус:** WARN  
**Строка отчёта:** `<FullName> belongs to <o>`

## Что это значит

Названный файл или папка внутри %ProgramData%\Domain OS принадлежит учётной записи, которая не является ни администратором, ни Windows (показан SID). Domain OS такие файлы не принимает: не читает и не использует.

## Что делать

Его записал не Domain OS, поэтому он никогда не используется. Удалите его, если не знаете, откуда он.

## Ожидается

`an administrator account or Windows`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 537. Страница создана скриптом `tools/gen-kb.py`.
