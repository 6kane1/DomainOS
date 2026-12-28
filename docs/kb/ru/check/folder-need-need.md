---
id: "folder-need-need"
title: "У папки данных нет нужного права"
section: "check"
area: "domain-os-data-folder"
order: 210
summary: "Папке данных нужны три разрешающих правила: SYSTEM FullControl, Administrators FullControl и Users ReadAndExecute."
sources: ["playbook/Executables/Check-DomainOS.ps1:523"]
generated: true
---

**Область проверки:** Папка данных Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `<need>: <need>`

## Что это значит

Папке данных нужны три разрешающих правила: SYSTEM FullControl, Administrators FullControl и Users ReadAndExecute. Названного в строке правила нет, и эта учётная запись не может работать с папкой так, как ожидает Domain OS.

## Что делать

Установите Domain OS снова через Domain OS Setup.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 523. Страница создана скриптом `tools/gen-kb.py`.
