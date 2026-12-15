---
id: "changes-path-key"
title: "Ключ реестра отличается"
section: "check"
area: "expected-changes"
order: 30
summary: "Плейбук создаёт или удаляет этот ключ реестра, а он не в ожидаемом состоянии: его нет, хотя должен быть, или он есть, хотя должен быть удалён."
sources: ["playbook/Executables/Check-DomainOS.ps1:353", "playbook/Executables/Check-DomainOS.ps1:357"]
generated: true
---

**Область проверки:** Изменения плейбука  
**Статус:** WARN/FAIL  
**Строка отчёта:** `<path> (key)`

## Что это значит

Плейбук создаёт или удаляет этот ключ реестра, а он не в ожидаемом состоянии: его нет, хотя должен быть, или он есть, хотя должен быть удалён. WARN значит, что ключ не читается (или у пункта стоит [check: warn]); FAIL означает реальное расхождение.

## Что делать

WARN: запустите проверку снова от администратора. FAIL: Установите Domain OS снова через Domain OS Setup (`DomainOS-Setup.exe --silent` ставит заново с опциями этого ПК).

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 353, 357. Страница создана скриптом `tools/gen-kb.py`.
