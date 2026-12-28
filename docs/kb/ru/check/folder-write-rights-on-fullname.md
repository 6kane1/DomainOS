---
id: "folder-write-rights-on-fullname"
title: "Другие учётные записи могут писать в файл в папке данных"
section: "check"
area: "domain-os-data-folder"
order: 240
summary: "Явное (не унаследованное) разрешающее правило на названный файл или папку внутри %ProgramData%\\Domain OS даёт права записи учётной записи, кроме SYSTEM, Administrators или TrustedInstaller."
sources: ["playbook/Executables/Check-DomainOS.ps1:540"]
generated: true
---

**Область проверки:** Папка данных Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `write rights on <FullName>`

## Что это значит

Явное (не унаследованное) разрешающее правило на названный файл или папку внутри %ProgramData%\Domain OS даёт права записи учётной записи, кроме SYSTEM, Administrators или TrustedInstaller. В поле found указаны эти учётные записи.

## Что делать

Установите Domain OS снова через Domain OS Setup.

## Ожидается

`none for other accounts`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 540. Страница создана скриптом `tools/gen-kb.py`.
