---
id: "health-component-store-dism-checkhealth"
title: "Хранилище компонентов повреждено"
section: "check"
area: "windows-health"
order: 780
summary: "Часть полной проверки: её выполняет кнопка **«Полная»** в разделе «Проверка» Domain OS Setup (быстрая проверка пропускает DISM и sfc)."
sources: ["playbook/Executables/Check-DomainOS.ps1:1054", "playbook/Executables/Check-DomainOS.ps1:1058", "playbook/Executables/Check-DomainOS.ps1:1059"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN/FAIL  
**Строка отчёта:** `Component store (DISM CheckHealth)`

## Что это значит

Часть полной проверки: её выполняет кнопка **«Полная»** в разделе «Проверка» Domain OS Setup (быстрая проверка пропускает DISM и sfc). Repair-WindowsImage -CheckHealth читает состояние хранилища компонентов. WARN: не удалось выполнить за 5 минут или произошла ошибка. FAIL Repairable: повреждения, которые DISM может исправить. FAIL другое состояние (NonRepairable): Windows не может восстановить себя сама.

## Что делать

WARN: запустите полную проверку ещё раз. FAIL Repairable: Выполните от администратора: DISM /Online /Cleanup-Image /RestoreHealth, затем перезагрузка и «Проверка» в Domain OS Setup. FAIL другое: Windows не может восстановить себя сама; помогает переустановка поверх (установщик Windows, «сохранить файлы и приложения»).

## Ожидается

`Healthy`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1054, 1058, 1059. Страница создана скриптом `tools/gen-kb.py`.
