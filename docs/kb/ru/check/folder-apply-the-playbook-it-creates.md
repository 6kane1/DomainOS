---
id: "folder-apply-the-playbook-it-creates"
title: "Папки данных Domain OS нет"
section: "check"
area: "domain-os-data-folder"
order: 170
summary: "По history.log Domain OS установлен, но папки %ProgramData%\\Domain OS нет."
sources: ["playbook/Executables/Check-DomainOS.ps1:510"]
generated: true
---

**Область проверки:** Папка данных Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `<d>`

## Что это значит

По history.log Domain OS установлен, но папки %ProgramData%\Domain OS нет. Это защищённая папка с журналами и сохранённым состоянием для отката. Без неё откату не из чего восстанавливать, журналов тоже нет.

## Что делать

Установите Domain OS снова через Domain OS Setup (`DomainOS-Setup.exe --silent` ставит заново с опциями этого ПК): установка создаёт папку с её защитой.

## Ожидается

`there`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 510. Страница создана скриптом `tools/gen-kb.py`.
