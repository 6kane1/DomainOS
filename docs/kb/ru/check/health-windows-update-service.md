---
id: "health-windows-update-service"
title: "Служба Центра обновления отключена или удалена"
section: "check"
area: "windows-health"
order: 840
summary: "FAIL «not disabled»: тип запуска wuauserv равен 4 (отключена)."
sources: ["playbook/Executables/Check-DomainOS.ps1:1002", "playbook/Executables/Check-DomainOS.ps1:1004"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** FAIL  
**Строка отчёта:** `Windows Update service`

## Что это значит

FAIL «not disabled»: тип запуска wuauserv равен 4 (отключена). FAIL «there»: службы нет. Domain OS никогда не выключает Центр обновления; это сделала другая программа, и обновления безопасности не приходят.

## Что делать

Отключена: Domain OS её не выключает, это сделала другая программа. Обновления безопасности не приходят; верните тип запуска «Вручную». Удалена: Центр обновления удалила другая программа; вернёт переустановка поверх (in-place upgrade).

## Ожидается

`not disabled`, `there`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1002, 1004. Страница создана скриптом `tools/gen-kb.py`.
