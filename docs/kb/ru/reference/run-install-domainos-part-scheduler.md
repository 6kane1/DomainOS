---
id: "run-install-domainos-part-scheduler"
title: "Скрипт Install-DomainOS.ps1 -Part Scheduler"
section: "reference"
area: "tools"
order: 20
summary: "Каждый скрипт Domain OS завершается с кодом 0, если сделал работу или делать было нечего; любой другой код останавливает установку, а причина пишется в %ProgramData%\\Domain OS\\Logs."
sources: ["playbook/Configuration/Tasks/software.yml:21", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Скрипт Domain OS `Install-DomainOS.ps1` (`playbook/Executables/Install-DomainOS.ps1`), аргументы: `-Part Scheduler`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | `install-scheduler` | все | [software.yml:21](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/software.yml#L21) |

## Зачем

Каждый скрипт Domain OS завершается с кодом 0, если сделал работу или делать было нечего; любой другой код останавливает установку, а причина пишется в %ProgramData%\Domain OS\Logs. Единственное исключение это шаг с библиотеками (ниже).

## Опция

Опция `install-scheduler` «Install the Domain OS app and start it with Windows» (Toolbox) в AME Wizard (включена по умолчанию). Toolbox: потоки игры, профили, очистка. Запускается вместе с Windows и сидит в трее. Удаляется как обычная программа.

## Как проверяется

Проверка ищет задачу автозапуска `\DomainScheduler` и программу Toolbox: нет или указывает не туда = FAIL.

## Как вернуть

Undo Domain OS возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше). Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/software.yml` (Domain OS tools), строка 21. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
