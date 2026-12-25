---
id: "hardware-hardware-errors-whea"
title: "Журнал аппаратных ошибок не читается"
section: "check"
area: "hardware-and-stability"
order: 1040
summary: "Чтение событий WHEA-Logger из журнала System не удалось (ошибка в поле found), поэтому аппаратные ошибки не проверены."
sources: ["playbook/Executables/Check-DomainOS.ps1:1234"]
generated: true
---

**Область проверки:** Железо и стабильность  
**Статус:** WARN  
**Строка отчёта:** `Hardware errors (WHEA)`

## Что это значит

Чтение событий WHEA-Logger из журнала System не удалось (ошибка в поле found), поэтому аппаратные ошибки не проверены.

## Что делать

Запустите проверку снова от администратора; если не ушло, посмотрите сами: Просмотр событий > System > источник WHEA-Logger.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1234. Страница создана скриптом `tools/gen-kb.py`.
