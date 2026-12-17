---
id: "undo-domain-os-setup"
title: "Копия Domain OS Setup в Program Files"
section: "check"
area: "undo-domain-os"
order: 280
summary: "Откат входит в Domain OS Setup: до любых изменений Setup копирует себя в `%ProgramFiles%\\Domain OS\\Setup\\DomainOS-Setup.exe`, и раздел «Откат» работает из этой копии."
sources: ["playbook/Executables/Check-DomainOS.ps1:571", "playbook/Executables/Check-DomainOS.ps1:573"]
generated: true
---

**Область проверки:** Откат Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `Domain OS Setup`

## Что это значит

Откат входит в Domain OS Setup: до любых изменений Setup копирует себя в `%ProgramFiles%\Domain OS\Setup\DomainOS-Setup.exe`, и раздел «Откат» работает из этой копии. FAIL «in ...»: копии нет, хотя Domain OS применена. FAIL «trusted owner»: владелец файла не SYSTEM, Administrators или TrustedInstaller, поэтому копия не используется.

## Что делать

Запустите Domain OS Setup ещё раз (скачанный вами `DomainOS-Setup.exe`): до любых изменений он кладёт туда свою копию.

## Ожидается

`in <setupExe>`, `trusted owner`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 571, 573. Страница создана скриптом `tools/gen-kb.py`.
