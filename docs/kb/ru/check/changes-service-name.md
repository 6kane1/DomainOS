---
id: "changes-service-name"
title: "Служба всё ещё зарегистрирована"
section: "check"
area: "expected-changes"
order: 40
summary: "Плейбук удаляет эту службу, но её ключ в HKLM\\SYSTEM\\CurrentControlSet\\Services ещё есть."
sources: ["playbook/Executables/Check-DomainOS.ps1:367"]
generated: true
---

**Область проверки:** Изменения плейбука  
**Статус:** FAIL  
**Строка отчёта:** `service <Name>`

## Что это значит

Плейбук удаляет эту службу, но её ключ в HKLM\SYSTEM\CurrentControlSet\Services ещё есть. Обычно не сработал шаг удаления, либо обновление Windows или программа зарегистрировали службу снова.

## Что делать

Установите Domain OS снова через Domain OS Setup (`DomainOS-Setup.exe --silent` ставит заново с опциями этого ПК); поищите в install.log строку FAILED про эту службу.

## Ожидается

`removed`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 367. Страница создана скриптом `tools/gen-kb.py`.
