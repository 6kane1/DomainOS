---
id: "notes-windows-is-held-on-26h2"
title: "Windows удерживается на 26H2 близко к концу обновлений"
section: "check"
area: "good-to-know"
order: 500
summary: "Domain OS удерживает Windows на своей версии политикой TargetReleaseVersion = 1, TargetReleaseVersionInfo = 26H2 (HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsUpdate)."
sources: ["playbook/Executables/Check-DomainOS.ps1:779"]
generated: true
---

**Область проверки:** Полезно знать  
**Статус:** WARN  
**Строка отчёта:** `Windows is held on 26H2`

## Что это значит

Domain OS удерживает Windows на своей версии политикой TargetReleaseVersion = 1, TargetReleaseVersionInfo = 26H2 (HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate). С апреля 2028 проверка предупреждает: обновления безопасности для 26H2 заканчиваются в октябре 2028.

## Что делать

Поставьте более новый Domain OS (он переносит закрепление; Domain OS Setup, раздел «Обновление») или снимите «Остаться на Windows 26H2» в Domain OS Setup и нажмите «Применить».

## Ожидается

`a version with security updates`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 779. Страница создана скриптом `tools/gen-kb.py`.
