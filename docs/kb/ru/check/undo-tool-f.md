---
id: "undo-tool-f"
title: "Инструмент отката отсутствует или недоверенный"
section: "check"
area: "undo-domain-os"
order: 280
summary: "Откату Domain OS нужны его скрипты в %ProgramFiles%\\Domain OS\\Tools (Undo-DomainOS.ps1 и файлы, которые он использует)."
sources: ["playbook/Executables/Check-DomainOS.ps1:569", "playbook/Executables/Check-DomainOS.ps1:571"]
generated: true
---

**Область проверки:** Откат Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `tool <f>`

## Что это значит

Откату Domain OS нужны его скрипты в %ProgramFiles%\Domain OS\Tools (Undo-DomainOS.ps1 и файлы, которые он использует). FAIL «in ...»: файла нет, хотя Domain OS установлен. FAIL «trusted owner»: владелец файла не SYSTEM, Administrators или TrustedInstaller, поэтому откат его не использует.

## Что делать

Примените плейбук снова (AME Wizard и `Domain-OS-<версия>.apbx`): он ставит инструменты первыми, до любых изменений.

## Ожидается

`in <toolsDir>`, `trusted owner`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 569, 571. Страница создана скриптом `tools/gen-kb.py`.
