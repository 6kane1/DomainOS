---
id: "run-set-keepafterupdates"
title: "Скрипт Set-KeepAfterUpdates.ps1"
section: "reference"
area: "interface"
order: 160
summary: "С 2.4.17: накопительное обновление (26300.10248) удалило эти пять значений на ПК автора."
sources: ["playbook/Configuration/Tasks/interface.yml:34", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Скрипт Domain OS `Set-KeepAfterUpdates.ps1` (`playbook/Executables/Set-KeepAfterUpdates.ps1`), аргументы: `нет`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | всегда | все | [interface.yml:34](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/interface.yml#L34) |

## Зачем

С 2.4.17: накопительное обновление (26300.10248) удалило эти пять значений на ПК автора. Задача (\Domain OS\Keep after updates, от SYSTEM) пишет те же пять значений при каждом запуске и больше ничего не делает; откат удаляет задачу.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Пять значений, которые пишет задача, проверяются как обычные значения реестра (см. карточки Cross Device Resume); сама задача проверяется вместе с задачами Domain OS (обычные права, без окна).

## Как вернуть

Undo Domain OS возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше).

## Источник

Файл задач `playbook/Configuration/Tasks/interface.yml` (Interface), строка 34. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
