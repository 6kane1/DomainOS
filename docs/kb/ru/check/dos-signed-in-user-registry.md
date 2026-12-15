---
id: "dos-signed-in-user-registry"
title: "Реестр вошедшего пользователя не найден"
section: "check"
area: "domain-os"
order: 1110
summary: "Только в проверке в конце установки."
sources: ["playbook/Executables/Check-DomainOS.ps1:1311"]
generated: true
---

**Область проверки:** Domain OS  
**Статус:** WARN  
**Строка отчёта:** `Signed-in user registry`

## Что это значит

Только в проверке в конце установки. Значения пользователя (HKCU) читаются из реестра вошедшей учётной записи; при запуске от SYSTEM берётся учётная запись за консолью. Ни той, ни другой не нашлось, поэтому значения пользователя пропущены.

## Что делать

Значения пользователя не проверены. Запустите Check Domain OS ещё раз (Пуск > Domain OS), находясь в своей учётной записи.

## Ожидается

`readable`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1311. Страница создана скриптом `tools/gen-kb.py`.
