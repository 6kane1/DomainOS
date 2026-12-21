---
id: "dos-expected-json-matches-name"
title: "Файл задач изменён после генерации expected.json"
section: "check"
area: "domain-os"
order: 1090
summary: "Только в проверке в конце установки."
sources: ["playbook/Executables/Check-DomainOS.ps1:1310"]
generated: true
---

**Область проверки:** Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `expected.json matches <Name>`

## Что это значит

Только в проверке в конце установки. В expected.json записан SHA256 каждого файла задач, из которого он собран; у названного файла в Configuration хеш другой. Тогда список ожидаемых изменений может не совпадать с тем, что реально сделала установка.

## Что делать

Сборка испорчена: запустите tools/gen-expected.py (это делает build.sh) и соберите плейбук заново.

## Ожидается

`the same file`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1310. Страница создана скриптом `tools/gen-kb.py`.
