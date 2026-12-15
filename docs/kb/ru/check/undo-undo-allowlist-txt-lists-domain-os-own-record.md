---
id: "undo-undo-allowlist-txt-lists-domain-os-own-record"
title: "Список отката называет собственную запись Domain OS"
section: "check"
area: "undo-domain-os"
order: 300
summary: "HKLM\\SOFTWARE\\Domain OS — собственная запись Domain OS (опции, версия), а не настройка Windows."
sources: ["playbook/Executables/Check-DomainOS.ps1:590"]
generated: true
---

**Область проверки:** Откат Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `undo-allowlist.txt lists Domain OS' own record`

## Что это значит

HKLM\SOFTWARE\Domain OS — собственная запись Domain OS (опции, версия), а не настройка Windows. FAIL: в undo-allowlist.txt есть что-то под этим ключом, а откат никогда не должен это записывать.

## Что делать

Примените плейбук снова (AME Wizard и `Domain-OS-<версия>.apbx`): он пишет чистый список.

## Ожидается

`nothing under HKLM\SOFTWARE\Domain OS`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 590. Страница создана скриптом `tools/gen-kb.py`.
