---
id: "folder-d-write-rights"
title: "Другие учётные записи могут писать в папку данных"
section: "check"
area: "domain-os-data-folder"
order: 220
summary: "Права записи (запись, дозапись, создание, удаление, смена прав, смена владельца) на %ProgramData%\\Domain OS должны быть только у SYSTEM, Administrators и TrustedInstaller."
sources: ["playbook/Executables/Check-DomainOS.ps1:526"]
generated: true
---

**Область проверки:** Папка данных Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `<d> write rights`

## Что это значит

Права записи (запись, дозапись, создание, удаление, смена прав, смена владельца) на %ProgramData%\Domain OS должны быть только у SYSTEM, Administrators и TrustedInstaller. В поле found перечислены учётные записи, у которых они есть кроме них.

## Что делать

Установите Domain OS снова через Domain OS Setup: установка их уберёт.

## Ожидается

`only SYSTEM, Administrators, TrustedInstaller`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 526. Страница создана скриптом `tools/gen-kb.py`.
