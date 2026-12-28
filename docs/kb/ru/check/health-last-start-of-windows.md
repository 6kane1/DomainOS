---
id: "health-last-start-of-windows"
title: "Windows ещё не запускалась полностью после применения Domain OS"
section: "check"
area: "windows-health"
order: 940
summary: "Событие Kernel-Boot 27 показывает, как запустилась Windows: полностью, с быстрым запуском или из гибернации."
sources: ["playbook/Executables/Check-DomainOS.ps1:1197"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN  
**Строка отчёта:** `Last start of Windows`

## Что это значит

Событие Kernel-Boot 27 показывает, как запустилась Windows: полностью, с быстрым запуском или из гибернации. Все запуски после применения Domain OS были вторым или третьим видом. Они возвращают ядро и драйверы такими, какими они были, поэтому изменения, которые читаются только при полном запуске, ещё не действуют.

## Что делать

Один раз: Пуск > Перезагрузка. «Завершение работы» при включённом быстром запуске её не заменяет.

## Ожидается

`a full start after Domain OS was applied`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1197. Страница создана скриптом `tools/gen-kb.py`.
