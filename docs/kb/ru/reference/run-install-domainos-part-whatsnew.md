---
id: "run-install-domainos-part-whatsnew"
title: "Скрипт Install-DomainOS.ps1 -Part WhatsNew"
section: "reference"
area: "tools"
order: 30
summary: "\"Что нового в Domain OS\" (Guide\\whats-new.html) открывается один раз при следующем входе после каждой установки, чтобы обновление показало, что изменилось (задача планировщика при входе, с обычными правами)."
sources: ["playbook/Configuration/Tasks/software.yml:34", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Скрипт Domain OS `Install-DomainOS.ps1` (`playbook/Executables/Install-DomainOS.ps1`), аргументы: `-Part WhatsNew`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | всегда | все | [software.yml:34](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/software.yml#L34) |

## Зачем

"Что нового в Domain OS" (Guide\whats-new.html) открывается один раз при следующем входе после каждой установки, чтобы обновление показало, что изменилось (задача планировщика при входе, с обычными правами). Она есть и в Пуск > Domain OS. Это единственная страница, которая открывается сама: инструкция по драйверам остаётся в Пуск > Domain OS > "First steps (drivers)".

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка ищет задачу автозапуска `\DomainScheduler` и программу Toolbox: нет или указывает не туда = FAIL.

## Как вернуть

Undo Domain OS возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше).

## Источник

Файл задач `playbook/Configuration/Tasks/software.yml` (Domain OS tools), строка 34. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
