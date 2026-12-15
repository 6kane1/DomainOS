---
id: "install-the-last-install-did-not-finish"
title: "Последняя установка не завершилась"
section: "check"
area: "installed-version-and-logs"
order: 420
summary: "history.log заканчивается записью «started» без «applied»: последняя установка была остановлена или прервана."
sources: ["playbook/Executables/Check-DomainOS.ps1:706"]
generated: true
---

**Область проверки:** Версия и журналы  
**Статус:** WARN  
**Строка отчёта:** `The last install did not finish`

## Что это значит

history.log заканчивается записью «started» без «applied»: последняя установка была остановлена или прервана. Её изменения есть на ПК до шага, на котором она встала; в поле found версия и время начала.

## Что делать

Установка была остановлена или прервана (смотрите строки FAILED в install.log и setup.log). Установите Domain OS снова через Domain OS Setup или выполните откат (Domain OS Setup, раздел «Откат»): состояние до установки сохранено.

## Ожидается

`finished`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 706. Страница создана скриптом `tools/gen-kb.py`.
