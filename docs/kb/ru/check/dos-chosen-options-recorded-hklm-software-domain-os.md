---
id: "dos-chosen-options-recorded-hklm-software-domain-os"
title: "Выбранные опции не записаны"
section: "check"
area: "domain-os"
order: 1250
summary: "Только в проверке в конце установки."
sources: ["playbook/Executables/Check-DomainOS.ps1:1748"]
generated: true
---

**Область проверки:** Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `Chosen options recorded (HKLM\SOFTWARE\Domain OS\Options)`

## Что это значит

Только в проверке в конце установки. Установка записывает отмеченные опции в HKLM\SOFTWARE\Domain OS\Options (Tasks\options.yml); по ним проверка решает, какие изменения ожидать. Ключа нет, значит этот шаг установки не выполнился.

## Что делать

Tasks\options.yml не выполнился. Найдите причину в install.log и установите Domain OS снова через Domain OS Setup.

## Ожидается

`there`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1748. Страница создана скриптом `tools/gen-kb.py`.
