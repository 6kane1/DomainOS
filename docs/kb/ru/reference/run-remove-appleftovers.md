---
id: "run-remove-appleftovers"
title: "Скрипт Remove-AppLeftovers.ps1"
section: "reference"
area: "apps"
order: 870
summary: "Остатки удалённых приложений (пункты Пуска без значка с именем «ms-resource:...» или Teams, Outlook, Copilot, снова зарегистрированные для вошедшей учётной записи) удаляются и проверяются ещё раз при следующем входе."
sources: ["playbook/Configuration/Tasks/software.yml:64", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Скрипт Domain OS `Remove-AppLeftovers.ps1` (`playbook/Executables/Remove-AppLeftovers.ps1`), аргументы: `нет`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | `apps-basic` | все | [software.yml:64](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/software.yml#L64) |

## Зачем

Остатки удалённых приложений (пункты Пуска без значка с именем «ms-resource:...» или Teams, Outlook, Copilot, снова зарегистрированные для вошедшей учётной записи) удаляются и проверяются ещё раз при следующем входе.

## Опция

Опция `apps-basic` «Убрать предустановленные приложения» в Domain OS Setup (включена по умолчанию). Убирает рекламные и редко нужные приложения у всех пользователей и из образа для новых. Store, Xbox, Edge, Калькулятор и Блокнот остаются.

## Как проверяется

Сам запуск скрипта не проверяется: скрипт завершает установку с ошибкой, если не смог сделать свою работу (код выхода не 0), причина пишется в `%ProgramData%\Domain OS\Logs\install.log`. Проверка показывает строки FAILED последней установки.

## Как вернуть

Откат возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше). Только эту опцию: снимите её в Domain OS Setup (раздел «Установка») и нажмите «Применить»; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/software.yml` (Domain OS tools), строка 64. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
