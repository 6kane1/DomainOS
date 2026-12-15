---
id: "run-set-drivelabel"
title: "Скрипт Set-DriveLabel.ps1"
section: "reference"
area: "interface"
order: 250
summary: "Имя «Domain OS» (с 2.4.3): winver («Этот продукт лицензирован ..."
sources: ["playbook/Configuration/Tasks/interface.yml:84", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Скрипт Domain OS `Set-DriveLabel.ps1` (`playbook/Executables/Set-DriveLabel.ps1`), аргументы: `нет`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | всегда | все | [interface.yml:84](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/interface.yml#L84) |

## Зачем

Имя «Domain OS» (с 2.4.3): winver («Этот продукт лицензирован ... для:») показывает Domain OS как зарегистрированного владельца и организацию, а диск Windows в проводнике называется «Domain OS». Только внешний вид. Значения реестра сохраняются вместе со всеми остальными, откат их возвращает; метку диска сохраняет и возвращает Set-DriveLabel.ps1.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Сам запуск скрипта не проверяется: скрипт завершает установку с ошибкой, если не смог сделать свою работу (код выхода не 0), причина пишется в `%ProgramData%\Domain OS\Logs\install.log`. Проверка показывает строки FAILED последней установки.

## Как вернуть

Undo Domain OS возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше).

## Источник

Файл задач `playbook/Configuration/Tasks/interface.yml` (Interface), строка 84. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
