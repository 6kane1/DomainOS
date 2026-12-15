---
id: "dos-expected-json-belongs-to-this-playbook"
title: "expected.json от другой версии плейбука"
section: "check"
area: "domain-os"
order: 1080
summary: "Только в проверке в конце установки."
sources: ["playbook/Executables/Check-DomainOS.ps1:1305"]
generated: true
---

**Область проверки:** Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `expected.json belongs to this playbook`

## Что это значит

Только в проверке в конце установки. Версия внутри expected.json сравнивается с <Version> в playbook.conf. Расхождение значит, что плейбук собран со старым списком и проверка сравнивала бы ПК не с теми изменениями. Это ошибка сборки, а не ПК.

## Что делать

Сборка испорчена: expected.json не сгенерирован (tools/gen-expected.py). Возьмите правильно собранный плейбук; при своей сборке запустите tools/gen-expected.py (это делает build.sh) и соберите заново.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1305. Страница создана скриптом `tools/gen-kb.py`.
