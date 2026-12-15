---
id: "run-set-upkeep"
title: "Скрипт Set-Upkeep.ps1"
section: "reference"
area: "gaming"
order: 210
summary: "То, что выполнялось в автоматическом обслуживании и терять нельзя (повторный TRIM дисков, очистка хранилища компонентов, быстрая проверка Defender), выполняется раз в неделю во время простоя ПК собственной задачей Dom..."
sources: ["playbook/Configuration/Tasks/gaming.yml:83", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Скрипт Domain OS `Set-Upkeep.ps1` (`playbook/Executables/Set-Upkeep.ps1`), аргументы: `нет`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | всегда | все | [gaming.yml:83](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/gaming.yml#L83) |

## Зачем

То, что выполнялось в автоматическом обслуживании и терять нельзя (повторный TRIM дисков, очистка хранилища компонентов, быстрая проверка Defender), выполняется раз в неделю во время простоя ПК собственной задачей Domain OS \Domain OS\Weekly upkeep (с 2.4.8). Откат её удаляет.

Раздел файла: Меньше фоновых прерываний (с 2.4.6; по документации Microsoft и открытым исследованиям).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка ищет задачу `\Domain OS\Weekly upkeep`: нет, отключена или не запускалась 30 дней = WARN.

## Как вернуть

Undo Domain OS возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше).

## Источник

Файл задач `playbook/Configuration/Tasks/gaming.yml` (Gaming settings), строка 83. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
