---
id: "run-remove-appleftovers-max"
title: "Скрипт Remove-AppLeftovers.ps1 -Max"
section: "reference"
area: "apps"
order: 880
summary: "Остатки удалённых приложений (пункты Пуска без значка с именем «ms-resource:...» или Teams, Outlook, Copilot, снова зарегистрированные для вошедшей учётной записи) удаляются и проверяются ещё раз при следующем входе."
sources: ["playbook/Configuration/Tasks/software.yml:84", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Скрипт Domain OS `Remove-AppLeftovers.ps1` (`playbook/Executables/Remove-AppLeftovers.ps1`), аргументы: `-Max`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | `apps-max` | все | [software.yml:84](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/software.yml#L84) |

## Зачем

Остатки удалённых приложений (пункты Пуска без значка с именем «ms-resource:...» или Teams, Outlook, Copilot, снова зарегистрированные для вошедшей учётной записи) удаляются и проверяются ещё раз при следующем входе.

## Опция

Опция `apps-max` «Maximum: also Xbox app, Photos, Camera, Clock» (Убрать по максимуму) в AME Wizard (выключена по умолчанию). Вдобавок убирает приложение Xbox, Фото, Камеру, Часы и другие. Службы Xbox для игр остаются.

## Как проверяется

Сам запуск скрипта не проверяется: скрипт завершает установку с ошибкой, если не смог сделать свою работу (код выхода не 0), причина пишется в `%ProgramData%\Domain OS\Logs\install.log`. Проверка показывает строки FAILED последней установки.

## Как вернуть

Undo Domain OS возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше). Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/software.yml` (Domain OS tools), строка 84. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
