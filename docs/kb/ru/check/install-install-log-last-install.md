---
id: "install-install-log-last-install"
title: "Строка FAILED в install.log"
section: "check"
area: "installed-version-and-logs"
order: 450
summary: "Проверка читает %ProgramData%\\Domain OS\\Logs\\install.log начиная с последней строки [Edition] (начало последней установки) и показывает каждую строку с FAILED (до 20)."
sources: ["playbook/Executables/Check-DomainOS.ps1:726"]
generated: true
---

**Область проверки:** Версия и журналы  
**Статус:** FAIL  
**Строка отчёта:** `install.log (last install)`

## Что это значит

Проверка читает %ProgramData%\Domain OS\Logs\install.log начиная с последней строки [Edition] (начало последней установки) и показывает каждую строку с FAILED (до 20). Каждая такая строка это шаг установки, который не удался или на котором установка остановилась; в поле found сама строка.

## Что делать

Здесь установка остановилась или шаг не удался: устраните причину, названную в строке, и примените плейбук снова.

## Ожидается

`no FAILED line`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 726. Страница создана скриптом `tools/gen-kb.py`.
