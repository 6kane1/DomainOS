---
id: "changes-installed-apps"
title: "Список установленных приложений не читается"
section: "check"
area: "expected-changes"
order: 80
summary: "Чтобы проверить приложения, которые удаляет плейбук, проверка читает Get-AppxPackage -AllUsers."
sources: ["playbook/Executables/Check-DomainOS.ps1:421"]
generated: true
---

**Область проверки:** Изменения плейбука  
**Статус:** WARN  
**Строка отчёта:** `Installed apps`

## Что это значит

Чтобы проверить приложения, которые удаляет плейбук, проверка читает Get-AppxPackage -AllUsers. Этот вызов не сработал (ошибка в поле found), поэтому удалённые приложения в этот раз не проверены.

## Что делать

Запустите проверку снова от администратора. Если ошибка остаётся, проблема в службе развёртывания AppX (AppXSvc) или хранилище пакетов: смотрите текст ошибки.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 421. Страница создана скриптом `tools/gen-kb.py`.
