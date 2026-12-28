---
id: "folder-d-inheritance"
title: "Папка данных наследует права"
section: "check"
area: "domain-os-data-folder"
order: 200
summary: "У %ProgramData%\\Domain OS свои права с выключенным наследованием."
sources: ["playbook/Executables/Check-DomainOS.ps1:519"]
generated: true
---

**Область проверки:** Папка данных Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `<d> inheritance`

## Что это значит

У %ProgramData%\Domain OS свои права с выключенным наследованием. Здесь наследование включено, и папка получает права ProgramData, а они позволяют обычным пользователям создавать в ней файлы.

## Что делать

Установите Domain OS снова через Domain OS Setup: установка задаёт папке её собственные права.

## Ожидается

`off`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 519. Страница создана скриптом `tools/gen-kb.py`.
