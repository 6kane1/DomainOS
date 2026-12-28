---
id: "install-options-chosen-at-the-install"
title: "Выбранные опции не записаны"
section: "check"
area: "installed-version-and-logs"
order: 440
summary: "Domain OS на ПК есть, но ключа HKLM\\SOFTWARE\\Domain OS\\Options нет."
sources: ["playbook/Executables/Check-DomainOS.ps1:718"]
generated: true
---

**Область проверки:** Версия и журналы  
**Статус:** WARN  
**Строка отчёта:** `Options chosen at the install`

## Что это значит

Domain OS на ПК есть, но ключа HKLM\SOFTWARE\Domain OS\Options нет. Версии до записи опций его не создавали, поэтому проверка не знает, какие зависящие от опций изменения ожидать.

## Что делать

Установлено более ранней версией: установите Domain OS снова через Domain OS Setup, тогда проверится всё.

## Ожидается

`recorded in HKLM\SOFTWARE\Domain OS\Options`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 718. Страница создана скриптом `tools/gen-kb.py`.
