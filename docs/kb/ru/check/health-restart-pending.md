---
id: "health-restart-pending"
title: "Ожидается перезагрузка"
section: "check"
area: "windows-health"
order: 830
summary: "Windows ждёт перезагрузки; причины в поле found (компоненты Windows: ключ RebootPending в Component Based Servicing; Центр обновления: его ключ RebootRequired; файлы для замены при следующем запуске: PendingFileRename..."
sources: ["playbook/Executables/Check-DomainOS.ps1:1106"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN  
**Строка отчёта:** `Restart pending`

## Что это значит

Windows ждёт перезагрузки; причины в поле found (компоненты Windows: ключ RebootPending в Component Based Servicing; Центр обновления: его ключ RebootRequired; файлы для замены при следующем запуске: PendingFileRenameOperations).

## Что делать

Перезагрузите компьютер (после установки Domain OS это ожидаемо).

## Ожидается

`none`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1106. Страница создана скриптом `tools/gen-kb.py`.
