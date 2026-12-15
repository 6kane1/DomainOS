---
id: "changes-apps-for-new-accounts"
title: "Список приложений для новых учётных записей не читается"
section: "check"
area: "expected-changes"
order: 90
summary: "Проверка читает Get-AppxProvisionedPackage -Online, чтобы узнать, не подготовлены ли удалённые приложения для новых учётных записей."
sources: ["playbook/Executables/Check-DomainOS.ps1:422"]
generated: true
---

**Область проверки:** Изменения плейбука  
**Статус:** WARN  
**Строка отчёта:** `Apps for new accounts`

## Что это значит

Проверка читает Get-AppxProvisionedPackage -Online, чтобы узнать, не подготовлены ли удалённые приложения для новых учётных записей. Этот вызов не сработал, поэтому эта часть в этот раз не проверена.

## Что делать

Запустите проверку снова от администратора; если ошибка остаётся, смотрите её текст (часто DISM или служба обслуживания заняты: повторите после перезагрузки).

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 422. Страница создана скриптом `tools/gen-kb.py`.
