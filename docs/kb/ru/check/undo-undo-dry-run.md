---
id: "undo-undo-dry-run"
title: "Пробный прогон отката сообщает о проблеме"
section: "check"
area: "undo-domain-os"
order: 320
summary: "Результат Undo-DomainOS.ps1 -WhatIf."
sources: ["playbook/Executables/Check-DomainOS.ps1:610", "playbook/Executables/Check-DomainOS.ps1:611", "playbook/Executables/Check-DomainOS.ps1:612"]
generated: true
---

**Область проверки:** Откат Domain OS  
**Статус:** WARN/FAIL  
**Строка отчёта:** `Undo dry run`

## Что это значит

Результат Undo-DomainOS.ps1 -WhatIf. WARN: этому откату незнаком сохранённый пункт («Skipped ... not put back»), обычно его сохранила другая версия. FAIL «no failure»: строка FAILED, этот пункт откат не вернул бы. FAIL «exit code 0»: прогон завершился с другим кодом без строки FAILED; показаны последние строки вывода.

## Что делать

WARN: откат сохранит состояние и сообщит об этом. Поставьте новейший Domain OS: его откат знает все выпущенные версии. FAIL (строка FAILED): откат это не вернул бы; запустите проверку снова после перезагрузки; если не ушло, установите Domain OS снова (исходное состояние сохраняется) или обратитесь за помощью. FAIL (код выхода): приложите архив из раздела «Проверка» (в нём отчёт с последними строками вывода), когда просите помощи.

## Ожидается

`every saved item is known`, `no failure`, `exit code 0`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 610, 611, 612. Страница создана скриптом `tools/gen-kb.py`.
