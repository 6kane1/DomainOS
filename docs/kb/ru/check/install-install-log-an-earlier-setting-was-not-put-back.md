---
id: "install-install-log-an-earlier-setting-was-not-put-back"
title: "Прежняя настройка не возвращена"
section: "check"
area: "installed-version-and-logs"
order: 460
summary: "Строка NOT PUT BACK в части install.log о последней установке: обновление должно было вернуть настройку (опция больше не отмечена или настройка прежней версии) и не смогло."
sources: ["playbook/Executables/Check-DomainOS.ps1:729"]
generated: true
---

**Область проверки:** Версия и журналы  
**Статус:** WARN  
**Строка отчёта:** `install.log: an earlier setting was not put back`

## Что это значит

Строка NOT PUT BACK в части install.log о последней установке: обновление должно было вернуть настройку (опция больше не отмечена или настройка прежней версии) и не смогло.

## Что делать

Ничего не потеряно, исходное значение сохранено: следующая установка попробует снова, откат тоже.

## Ожидается

`put back`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 729. Страница создана скриптом `tools/gen-kb.py`.
