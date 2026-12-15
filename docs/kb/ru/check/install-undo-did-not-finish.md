---
id: "install-undo-did-not-finish"
title: "Откат не завершился"
section: "check"
area: "installed-version-and-logs"
order: 430
summary: "В history.log записано undo-incomplete: последний откат вернул не всё."
sources: ["playbook/Executables/Check-DomainOS.ps1:708"]
generated: true
---

**Область проверки:** Версия и журналы  
**Статус:** WARN  
**Строка отчёта:** `Undo did not finish`

## Что это значит

В history.log записано undo-incomplete: последний откат вернул не всё. Пока откат не завершится или плейбук не будет применён снова, изменения плейбука не сравниваются.

## Что делать

Перезагрузите ПК и выполните откат ещё раз (Domain OS Setup, раздел «Откат»; сохранённое состояние остаётся); смотрите %ProgramData%\Domain OS\Logs\undo.log. Изменения плейбука не сравниваются, пока откат не завершится или Domain OS не будет установлена снова.

## Ожидается

`all items put back`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 708. Страница создана скриптом `tools/gen-kb.py`.
