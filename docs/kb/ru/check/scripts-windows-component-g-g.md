---
id: "scripts-windows-component-g-g"
title: "Компонент Windows не удалён"
section: "check"
area: "script-results"
order: 130
summary: "Опции cap-no-face и cap-no-fax удаляют компоненты Windows «Распознавание лица Windows Hello» (Hello.Face.*) и «Факсы и сканирование» (Print.Fax.Scan~*) через Set-Capabilities.ps1."
sources: ["playbook/Executables/Check-DomainOS.ps1:479", "playbook/Executables/Check-DomainOS.ps1:481"]
generated: true
---

**Область проверки:** Результаты скриптов  
**Статус:** WARN  
**Строка отчёта:** `Windows component <g> (<g>)`

## Что это значит

Опции cap-no-face и cap-no-fax удаляют компоненты Windows «Распознавание лица Windows Hello» (Hello.Face.*) и «Факсы и сканирование» (Print.Fax.Scan~*) через Set-Capabilities.ps1. WARN: список установленных компонентов не прочитался вовремя, или компонент всё ещё установлен. Удаление может завершиться только после перезагрузки, а ошибка там не останавливает установку, поэтому это никогда не FAIL.

## Что делать

Удаление может завершиться только после перезагрузки. Если компонент остаётся, смотрите install.log (раздел [Capabilities]) и удалите его в Параметры > Система > Дополнительные компоненты. Если список не прочитался, запустите проверку ещё раз.

## Ожидается

`removed`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 479, 481. Страница создана скриптом `tools/gen-kb.py`.
