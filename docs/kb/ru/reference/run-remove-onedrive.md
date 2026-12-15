---
id: "run-remove-onedrive"
title: "Скрипт Remove-OneDrive.ps1"
section: "reference"
area: "apps"
order: 740
summary: "OneDrive удаляется его собственным деинсталлятором; ваши файлы остаются."
sources: ["playbook/Configuration/Tasks/apps.yml:101", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Скрипт Domain OS `Remove-OneDrive.ps1` (`playbook/Executables/Remove-OneDrive.ps1`), аргументы: `нет`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | `apps-onedrive` | все | [apps.yml:101](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/apps.yml#L101) |

## Зачем

OneDrive удаляется его собственным деинсталлятором; ваши файлы остаются. Установка останавливается, только если деинсталлятор есть, но не запускается.

Раздел файла: OneDrive.

## Опция

Опция `apps-onedrive` «Remove OneDrive» (Убрать OneDrive) в AME Wizard (включена по умолчанию). Удаляет приложение OneDrive. Файлы в облаке никуда не деваются, а файлы на этом ПК остаются в папке пользователя.

## Как проверяется

Сам запуск скрипта не проверяется: скрипт завершает установку с ошибкой, если не смог сделать свою работу (код выхода не 0), причина пишется в `%ProgramData%\Domain OS\Logs\install.log`. Проверка показывает строки FAILED последней установки.

## Как вернуть

Undo Domain OS возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше). Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/apps.yml` (Preinstalled apps), строка 101. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
