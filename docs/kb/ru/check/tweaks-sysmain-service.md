---
id: "tweaks-sysmain-service"
title: "SysMain не работает"
section: "check"
area: "third-party-tweaks"
order: 650
summary: "SysMain должна быть установлена, с типом запуска «Автоматически» и запущена."
sources: ["playbook/Executables/Check-DomainOS.ps1:866", "playbook/Executables/Check-DomainOS.ps1:878"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `SysMain service`

## Что это значит

SysMain должна быть установлена, с типом запуска «Автоматически» и запущена. WARN: службы нет вовсе, или её тип запуска или состояние другие. Без SysMain Windows теряет сжатие памяти и предзагрузку при запуске программ и ничего не выигрывает. Domain OS оставляет SysMain включённой.

## Что делать

С 2.6.1 отчёт называет причину. Отключена служба, которая ей нужна (FileInfo): от администратора sc.exe config FileInfo start= boot, затем перезагрузка. Тип запуска не «Автоматически»: services.msc > SysMain > Тип запуска «Автоматически» > Запустить. «Автоматически», но не работает: перезагрузите ПК и проверьте снова; если не помогло, ошибку назовёт Просмотр событий > Система, источник Service Control Manager.

## Ожидается

`Automatic, running`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 866, 878. Страница создана скриптом `tools/gen-kb.py`.
