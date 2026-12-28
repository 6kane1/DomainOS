---
id: "undo-undo-s-allow-list-lists-domain-os-own-record"
title: "В списке отката есть собственная запись Domain OS"
section: "check"
area: "undo-domain-os"
order: 300
summary: "В списке разрешённого не должно быть ничего из HKLM\\SOFTWARE\\Domain OS: это собственная запись Domain OS (опции и прочее), а не настройка Windows, которую нужно возвращать."
sources: ["playbook/Executables/Check-DomainOS.ps1:594"]
generated: true
---

**Область проверки:** Откат Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `Undo's allow-list lists Domain OS' own record`

## Что это значит

В списке разрешённого не должно быть ничего из HKLM\SOFTWARE\Domain OS: это собственная запись Domain OS (опции и прочее), а не настройка Windows, которую нужно возвращать. Такие строки означают, что список повреждён или правился вручную.

## Что делать

Установите Domain OS снова через Domain OS Setup: установка запишет список из своих файлов задач.

## Ожидается

`nothing under HKLM\SOFTWARE\Domain OS`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 594. Страница создана скриптом `tools/gen-kb.py`.
