---
id: "changes-service-name-running"
title: "Состояние службы отличается"
section: "check"
area: "expected-changes"
order: 60
summary: "Плейбук останавливает или запускает эту службу, а её текущее состояние другое."
sources: ["playbook/Executables/Check-DomainOS.ps1:396", "playbook/Executables/Check-DomainOS.ps1:397"]
generated: true
---

**Область проверки:** Изменения плейбука  
**Статус:** WARN/FAIL  
**Строка отчёта:** `service <Name> running`

## Что это значит

Плейбук останавливает или запускает эту службу, а её текущее состояние другое. Ожидалась остановленной, а работает: WARN, если служба уже отключена (Start = 4): её запустил триггер или зависимость во время установки, после перезагрузки она остановится; FAIL, если Start не равен 4. Ожидалась запущенной, а не работает: WARN.

## Что делать

WARN (disabled, stops after the restart): перезагрузите ПК. FAIL: причину показывает строка с типом запуска этой службы; установите Domain OS снова через Domain OS Setup (`DomainOS-Setup.exe --silent` ставит заново с опциями этого ПК). WARN (не работает): запустите её в services.msc или перезагрузите ПК; если остаётся остановленной, смотрите журнал событий Windows по этой службе.

## Ожидается

`stopped`, `running`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 396, 397. Страница создана скриптом `tools/gen-kb.py`.
