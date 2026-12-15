---
id: "tweaks-sysmain-service"
title: "SysMain не работает"
section: "check"
area: "third-party-tweaks"
order: 650
summary: "SysMain должна быть установлена, с типом запуска «Автоматически» и запущена."
sources: ["playbook/Executables/Check-DomainOS.ps1:861", "playbook/Executables/Check-DomainOS.ps1:862"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `SysMain service`

## Что это значит

SysMain должна быть установлена, с типом запуска «Автоматически» и запущена. WARN: службы нет вовсе, или её тип запуска или состояние другие. Без SysMain Windows теряет сжатие памяти и предзагрузку при запуске программ и ничего не выигрывает. Domain OS оставляет SysMain включённой.

## Что делать

Без SysMain Windows теряет сжатие памяти и предзагрузку и ничего не выигрывает. Вернуть: services.msc > SysMain > Тип запуска «Автоматически» > Запустить.

## Ожидается

`Automatic, running`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 861, 862. Страница создана скриптом `tools/gen-kb.py`.
