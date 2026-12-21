---
id: "health-disk-name"
title: "Проблема со здоровьем диска"
section: "check"
area: "windows-health"
order: 880
summary: "FAIL: Windows сообщает HealthStatus диска не Healthy."
sources: ["playbook/Executables/Check-DomainOS.ps1:1027", "playbook/Executables/Check-DomainOS.ps1:1028"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN/FAIL  
**Строка отчёта:** `Disk <Name>`

## Что это значит

FAIL: Windows сообщает HealthStatus диска не Healthy. WARN: диск исправен, но износ 90 % и больше или есть неисправленные ошибки чтения. В поле found состояние, износ, температура и ошибки чтения, если диск их сообщает.

## Что делать

FAIL: сейчас же сделайте резервную копию файлов и проверьте диск программой производителя. WARN: держите резервную копию; проверьте диск программой производителя.

## Ожидается

`Healthy`, `Healthy, little wear`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1027, 1028. Страница создана скриптом `tools/gen-kb.py`.
