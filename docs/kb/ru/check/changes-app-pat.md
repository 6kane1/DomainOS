---
id: "changes-app-pat"
title: "Удалённое приложение вернулось"
section: "check"
area: "expected-changes"
order: 100
summary: "Приложение, которое удаляет плейбук, снова найдено."
sources: ["playbook/Executables/Check-DomainOS.ps1:440", "playbook/Executables/Check-DomainOS.ps1:441", "playbook/Executables/Check-DomainOS.ps1:442", "playbook/Executables/Check-DomainOS.ps1:443"]
generated: true
---

**Область проверки:** Изменения плейбука  
**Статус:** WARN/FAIL  
**Строка отчёта:** `app <pat>`

## Что это значит

Приложение, которое удаляет плейбук, снова найдено. FAIL сразу после установки: оно ещё установлено у учётной записи или подготовлено для новых учётных записей. В последующих проверках: WARN, если оно только снова подготовлено для новых учётных записей (обычно это делает обновление Windows); установленное снова у учётной записи тогда показывается как INFO. WARN «staged»: Windows хранит копию, но ни у одной учётной записи оно не установлено.

## Что делать

WARN (для новых учётных записей): Windows поставит его новым учётным записям; повторное применение плейбука его удалит. WARN (staged): Windows хранит подготовленную копию; её удаляет проверка при следующем входе или следующая установка. FAIL: Примените плейбук снова (AME Wizard и `Domain-OS-<версия>.apbx`).

## Ожидается

`removed for new accounts`, `removed`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 440, 441, 442, 443. Страница создана скриптом `tools/gen-kb.py`.
