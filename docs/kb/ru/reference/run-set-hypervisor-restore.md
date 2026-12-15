---
id: "run-set-hypervisor-restore"
title: "Скрипт Set-Hypervisor.ps1 -Restore"
section: "reference"
area: "gaming"
order: 190
summary: "Версии с 1.5.7 по 1.6.0 ставили hypervisorlaunchtype off, если виртуализация была выключена в BIOS."
sources: ["playbook/Configuration/Tasks/gaming.yml:67", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Скрипт Domain OS `Set-Hypervisor.ps1` (`playbook/Executables/Set-Hypervisor.ps1`), аргументы: `-Restore`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | всегда | все | [gaming.yml:67](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/gaming.yml#L67) |

## Зачем

Версии с 1.5.7 по 1.6.0 ставили hypervisorlaunchtype off, если виртуализация была выключена в BIOS. Если потом включить виртуализацию, целостность памяти / VBS молча не запустились бы, поэтому этот шаг убран: здесь возвращается прежнее значение (на ПК, который скрипт никогда не менял, он ничего не делает).

Раздел файла: Запись и Game Bar выключены (с 1.6.8); игровой режим остаётся включённым.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Сам запуск скрипта не проверяется: скрипт завершает установку с ошибкой, если не смог сделать свою работу (код выхода не 0), причина пишется в `%ProgramData%\Domain OS\Logs\install.log`. Проверка показывает строки FAILED последней установки.

## Как вернуть

Undo Domain OS возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше).

## Источник

Файл задач `playbook/Configuration/Tasks/gaming.yml` (Gaming settings), строка 67. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
