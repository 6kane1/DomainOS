---
id: "tasks-domain-net-left-over"
title: "Остатки Domain Net"
section: "check"
area: "domain-os-scheduled-tasks"
order: 370
summary: "Domain Net (версии 2.4.12-2.5.2) больше не входит в Domain OS; установка или обновление начиная с 2.5.3 его удаляет."
sources: ["playbook/Executables/Check-DomainOS.ps1:677"]
generated: true
---

**Область проверки:** Задачи Domain OS  
**Статус:** WARN  
**Строка отчёта:** `Domain Net left over`

## Что это значит

Domain Net (версии 2.4.12-2.5.2) больше не входит в Domain OS; установка или обновление начиная с 2.5.3 его удаляет. Что-то от него осталось: папки в Program Files или ProgramData, ярлык в меню «Пуск», задача \Domain OS\Domain Net или работающий процесс DomainNet / domain-net.

## Что делать

Установите Domain OS снова через Domain OS Setup (`DomainOS-Setup.exe --silent` ставит заново с опциями этого ПК) (установка или обновление удаляют Domain Net) или выполните откат (Domain OS Setup, раздел «Откат»); занятый файл удалится после перезагрузки.

## Ожидается

`not there (removed since 2.5.3)`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 677. Страница создана скриптом `tools/gen-kb.py`.
