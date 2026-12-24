---
id: "dos-the-list-of-expected-changes-expected-json-canno"
title: "Список ожидаемых изменений не читается"
section: "check"
area: "domain-os"
order: 10
summary: "Проверка сравнивает ПК с expected.json: это список всех изменений плейбука, его собирают при сборке из файлов задач."
sources: ["playbook/Executables/Check-DomainOS.ps1:177"]
generated: true
---

**Область проверки:** Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `The list of expected changes (expected.json) cannot be read`

## Что это значит

Проверка сравнивает ПК с expected.json: это список всех изменений плейбука, его собирают при сборке из файлов задач. FAIL значит, что файла нет рядом с проверкой, он не разбирается или в нём нет ни одного пункта, поэтому раздел «Изменения плейбука» не проверяется вовсе. Точная ошибка указана в поле found.

## Что делать

Установите Domain OS снова через Domain OS Setup (`DomainOS-Setup.exe --silent` ставит заново с опциями этого ПК): проверка и её список идут вместе с Setup.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 177. Страница создана скриптом `tools/gen-kb.py`.
