---
id: "run-set-startpins"
title: "Скрипт Set-StartPins.ps1"
section: "reference"
area: "apps"
order: 890
summary: "Закрепления в меню Пуск собираются заново из установленных программ (плитки удалённых приложений исчезают)."
sources: ["playbook/Configuration/Tasks/software.yml:95", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Скрипт Domain OS `Set-StartPins.ps1` (`playbook/Executables/Set-StartPins.ps1`), аргументы: `нет`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | `apps-basic` | все | [software.yml:95](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/software.yml#L95) |

## Зачем

Закрепления в меню Пуск собираются заново из установленных программ (плитки удалённых приложений исчезают). Только при первой установке.

## Опция

Опция `apps-basic` «Remove preinstalled apps (news, Teams, Copilot, ...)» (Убрать предустановленные приложения) в AME Wizard (включена по умолчанию). Убирает рекламные и редко нужные приложения у всех пользователей и из образа для новых. Store, Xbox, Edge, Калькулятор и Блокнот остаются.

## Как проверяется

Сам запуск скрипта не проверяется: скрипт завершает установку с ошибкой, если не смог сделать свою работу (код выхода не 0), причина пишется в `%ProgramData%\Domain OS\Logs\install.log`. Проверка показывает строки FAILED последней установки.

## Как вернуть

Undo Domain OS возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше). Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/software.yml` (Domain OS tools), строка 95. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
