---
id: "undo-undo-s-allow-list-does-not-cover-everything-the"
title: "Список разрешённого для отката неполный"
section: "check"
area: "undo-domain-os"
order: 290
summary: "Откат возвращает только значения реестра, службы и задачи из своего списка разрешённого (undo-allowlist.txt, собирается из файлов задач)."
sources: ["playbook/Executables/Check-DomainOS.ps1:592"]
generated: true
---

**Область проверки:** Откат Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `Undo's allow-list does not cover everything the playbook changes`

## Что это значит

Откат возвращает только значения реестра, службы и задачи из своего списка разрешённого (undo-allowlist.txt, собирается из файлов задач). Проверка сравнивает этот список со всеми значениями, службами и задачами в expected.json; в поле found до десяти пунктов, которых в нём нет. Эти пункты откат бы не вернул.

## Что делать

Установите Domain OS снова через Domain OS Setup: установка запишет список из своих файлов задач.

## Ожидается

`<n> items`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 592. Страница создана скриптом `tools/gen-kb.py`.
