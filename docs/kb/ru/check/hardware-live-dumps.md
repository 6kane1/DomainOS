---
id: "hardware-live-dumps"
title: "Живые дампы не читаются"
section: "check"
area: "hardware-and-stability"
order: 990
summary: "Папку C:\\Windows\\LiveKernelReports не удалось прочитать (ошибка в найденном тексте)."
sources: ["playbook/Executables/Check-DomainOS.ps1:1308"]
generated: true
---

**Область проверки:** Железо и стабильность  
**Статус:** WARN  
**Строка отчёта:** `Live dumps`

## Что это значит

Папку C:\Windows\LiveKernelReports не удалось прочитать (ошибка в найденном тексте).

## Что делать

Запустите проверку снова от администратора.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1308. Страница создана скриптом `tools/gen-kb.py`.
