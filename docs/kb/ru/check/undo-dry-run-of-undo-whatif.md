---
id: "undo-dry-run-of-undo-whatif"
title: "Пробный прогон отката не завершился"
section: "check"
area: "undo-domain-os"
order: 310
summary: "Проверка запускает Undo-DomainOS.ps1 -WhatIf: он только показывает, что сделал бы откат, и ничего не меняет."
sources: ["playbook/Executables/Check-DomainOS.ps1:600"]
generated: true
---

**Область проверки:** Откат Domain OS  
**Статус:** WARN  
**Строка отчёта:** `Dry run of Undo (-WhatIf)`

## Что это значит

Проверка запускает Undo-DomainOS.ps1 -WhatIf: он только показывает, что сделал бы откат, и ничего не меняет. Ответа не было 4 минуты, поэтому неизвестно, сработал бы откат.

## Что делать

Запустите Undo Domain OS с -WhatIf вручную и посмотрите, где он останавливается.

## Ожидается

`finishes`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 600. Страница создана скриптом `tools/gen-kb.py`.
