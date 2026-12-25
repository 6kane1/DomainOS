---
id: "hardware-debugging-modes"
title: "Отладочные режимы не читаются"
section: "check"
area: "hardware-and-stability"
order: 1000
summary: "Параметры запуска Windows не удалось прочитать из реестра (ошибка в найденном тексте)."
sources: ["playbook/Executables/Check-DomainOS.ps1:1184"]
generated: true
---

**Область проверки:** Железо и стабильность  
**Статус:** WARN  
**Строка отчёта:** `Debugging modes`

## Что это значит

Параметры запуска Windows не удалось прочитать из реестра (ошибка в найденном тексте).

## Что делать

Запустите проверку снова от администратора.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1184. Страница создана скриптом `tools/gen-kb.py`.
