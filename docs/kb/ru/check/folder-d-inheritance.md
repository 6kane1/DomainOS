---
id: "folder-d-inheritance"
title: "Папка данных наследует права"
section: "check"
area: "domain-os-data-folder"
order: 200
summary: "У %ProgramData%\\Domain OS свои права с выключенным наследованием."
sources: ["playbook/Executables/Check-DomainOS.ps1:518"]
generated: true
---

**Область проверки:** Папка данных Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `<d> inheritance`

## Что это значит

У %ProgramData%\Domain OS свои права с выключенным наследованием. Здесь наследование включено, и папка получает права ProgramData, а они позволяют обычным пользователям создавать в ней файлы.

## Что делать

Примените плейбук снова: он задаёт папке её собственные права.

## Ожидается

`off`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 518. Страница создана скриптом `tools/gen-kb.py`.
