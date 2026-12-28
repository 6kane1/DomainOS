---
id: "changes-undecided-item-s-depend-on-options-and-the-chose"
title: "Опции не записаны: часть пунктов не проверить"
section: "check"
area: "expected-changes"
order: 160
summary: "Часть изменений в expected.json зависит от опций."
sources: ["playbook/Executables/Check-DomainOS.ps1:500"]
generated: true
---

**Область проверки:** Изменения плейбука  
**Статус:** WARN  
**Строка отчёта:** `<undecided> item(s) depend on options, and the chosen options are not recorded on this PC`

## Что это значит

Часть изменений в expected.json зависит от опций. Отмеченные опции читаются из HKLM\SOFTWARE\Domain OS\Options; на этом ПК они не записаны, поэтому проверка не может решить, должны ли эти пункты быть, и пропускает их. Так бывает после установки версией, которая ещё не записывала опции.

## Что делать

Установлено версией, которая ещё не записывала опции: установите Domain OS снова через Domain OS Setup, тогда проверится всё.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 500. Страница создана скриптом `tools/gen-kb.py`.
