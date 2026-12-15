---
id: "tweaks-the-queue-only-fills-when"
title: "Очередь ввода мыши или клавиатуры уменьшена"
section: "check"
area: "third-party-tweaks"
order: 610
summary: "MouseDataQueueSize (mouclass) или KeyboardDataQueueSize (kbdclass) в HKLM\\SYSTEM\\CurrentControlSet\\Services\\<драйвер>\\Parameters задан от 1 до 99."
sources: ["playbook/Executables/Check-DomainOS.ps1:838"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `<p>`

## Что это значит

MouseDataQueueSize (mouclass) или KeyboardDataQueueSize (kbdclass) в HKLM\SYSTEM\CurrentControlSet\Services\<драйвер>\Parameters задан от 1 до 99. Очередь заполняется только когда ПК занят: маленькая очередь тогда теряет ввод и ничего не ускоряет. Сам Domain OS это значение не задаёт: его записала другая программа или старый твик.

## Что делать

Вернуть: reg delete "HKLM\SYSTEM\CurrentControlSet\Services\mouclass\Parameters" /v MouseDataQueueSize /f (или "HKLM\SYSTEM\CurrentControlSet\Services\kbdclass\Parameters" /v KeyboardDataQueueSize /f), затем перезагрузка

## Ожидается

`100 or missing`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 838. Страница создана скриптом `tools/gen-kb.py`.
