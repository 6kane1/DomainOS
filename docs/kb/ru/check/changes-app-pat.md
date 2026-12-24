---
id: "changes-app-pat"
title: "Удалённое приложение вернулось"
section: "check"
area: "expected-changes"
order: 100
summary: "Приложение, которое удаляет плейбук, снова найдено."
sources: ["playbook/Executables/Check-DomainOS.ps1:444", "playbook/Executables/Check-DomainOS.ps1:445", "playbook/Executables/Check-DomainOS.ps1:446", "playbook/Executables/Check-DomainOS.ps1:447"]
generated: true
---

**Область проверки:** Изменения плейбука  
**Статус:** WARN/FAIL  
**Строка отчёта:** `app <pat>`

## Что это значит

Приложение, которое удаляет плейбук, снова найдено. FAIL сразу после установки: оно ещё установлено у учётной записи или подготовлено для новых учётных записей. В последующих проверках: WARN, если оно только снова подготовлено для новых учётных записей (обычно это делает обновление Windows); установленное снова у учётной записи тогда показывается как INFO. WARN «staged»: Windows хранит копию, но ни у одной учётной записи оно не установлено.

## Что делать

WARN (для новых учётных записей): Windows поставит его новым учётным записям; повторная установка Domain OS его удалит. WARN (staged): Windows хранит подготовленную копию; её удаляет проверка при следующем входе или следующая установка. FAIL: Установите Domain OS снова через Domain OS Setup (`DomainOS-Setup.exe --silent` ставит заново с опциями этого ПК).

## Ожидается

`removed for new accounts`, `removed`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 444, 445, 446, 447. Страница создана скриптом `tools/gen-kb.py`.
