---
id: "folder-fullname"
title: "Права файла в папке данных не читаются"
section: "check"
area: "domain-os-data-folder"
order: 260
summary: "При обходе %ProgramData%\\Domain OS проверка не смогла прочитать права названного элемента (ошибка в поле found)."
sources: ["playbook/Executables/Check-DomainOS.ps1:543"]
generated: true
---

**Область проверки:** Папка данных Domain OS  
**Статус:** WARN  
**Строка отчёта:** `<FullName>`

## Что это значит

При обходе %ProgramData%\Domain OS проверка не смогла прочитать права названного элемента (ошибка в поле found). Его владелец и права записи поэтому не проверены.

## Что делать

Запустите проверку снова от администратора. Если ошибка остаётся, установите Domain OS снова через Domain OS Setup: установка чинит папку.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 543. Страница создана скриптом `tools/gen-kb.py`.
