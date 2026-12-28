---
id: "health-settings-windows-update"
title: "Центр обновления не срабатывал 14 дней"
section: "check"
area: "windows-health"
order: 850
summary: "Собственная запись Центра обновления (Microsoft.Update.AutoUpdate) показывает, что последний успешный поиск обновлений или последняя успешная установка были больше 14 дней назад или не было никогда."
sources: ["playbook/Executables/Check-DomainOS.ps1:1108", "playbook/Executables/Check-DomainOS.ps1:1109"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN  
**Строка отчёта:** `<p>`

## Что это значит

Собственная запись Центра обновления (Microsoft.Update.AutoUpdate) показывает, что последний успешный поиск обновлений или последняя успешная установка были больше 14 дней назад или не было никогда. Сама проверка поиск не запускает.

## Что делать

Параметры > Центр обновления Windows > Проверить наличие обновлений.

## Ожидается

`within 14 days`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1108, 1109. Страница создана скриптом `tools/gen-kb.py`.
