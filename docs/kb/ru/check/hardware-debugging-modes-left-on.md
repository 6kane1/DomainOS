---
id: "hardware-debugging-modes-left-on"
title: "Включены отладочные режимы"
section: "check"
area: "hardware-and-stability"
order: 1020
summary: "Windows запущена в режиме для разработчиков драйверов или для ремонта: Driver Verifier (постоянно проверяет драйверы и замедляет их), тестовые подписи или отключённая проверка подписей драйверов (загружаются неподписа..."
sources: ["playbook/Executables/Check-DomainOS.ps1:1326"]
generated: true
---

**Область проверки:** Железо и стабильность  
**Статус:** WARN  
**Строка отчёта:** `Debugging modes left on`

## Что это значит

Windows запущена в режиме для разработчиков драйверов или для ремонта: Driver Verifier (постоянно проверяет драйверы и замедляет их), тестовые подписи или отключённая проверка подписей драйверов (загружаются неподписанные драйверы, античит может не запуститься), отладка ядра или безопасный режим.

## Что делать

Если режим вам не нужен, от администратора: verifier /reset; bcdedit /set testsigning off; bcdedit /set nointegritychecks off; bcdedit /debug off; bcdedit /deletevalue {current} safeboot. Нужна только команда для названного режима, затем перезагрузка.

## Ожидается

`none`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1326. Страница создана скриптом `tools/gen-kb.py`.
