---
id: "undo-undo-allowlist-txt-does-not-cover-everything-the"
title: "Список разрешённого отката неполный"
section: "check"
area: "undo-domain-os"
order: 290
summary: "undo-allowlist.txt рядом с откатом перечисляет каждое значение реестра, службу и задачу, которые откат может вернуть."
sources: ["playbook/Executables/Check-DomainOS.ps1:588"]
generated: true
---

**Область проверки:** Откат Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `undo-allowlist.txt does not cover everything the playbook changes`

## Что это значит

undo-allowlist.txt рядом с откатом перечисляет каждое значение реестра, службу и задачу, которые откат может вернуть. Он пишется из файлов задач при установке. FAIL: часть изменений плейбука в нём нет, и откат отказался бы их возвращать.

## Что делать

Примените плейбук снова (AME Wizard и `Domain-OS-<версия>.apbx`): он пишет список из своих файлов задач.

## Ожидается

`<n> items`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 588. Страница создана скриптом `tools/gen-kb.py`.
