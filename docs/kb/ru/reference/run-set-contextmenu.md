---
id: "run-set-contextmenu"
title: "Скрипт Set-ContextMenu.ps1"
section: "reference"
area: "interface"
order: 220
summary: "Дополнительные пункты контекстного меню (с 2.4.15): у файлов «Контрольная сумма SHA-256» и «Разблокировать»; у папок «Терминал здесь от администратора» и «Показать или скрыть скрытые файлы»; на рабочем столе подменю «..."
sources: ["playbook/Configuration/Tasks/interface.yml:69", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Скрипт Domain OS `Set-ContextMenu.ps1` (`playbook/Executables/Set-ContextMenu.ps1`), аргументы: `нет`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | всегда | все | [interface.yml:69](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/interface.yml#L69) |

## Зачем

Дополнительные пункты контекстного меню (с 2.4.15): у файлов «Контрольная сумма SHA-256» и «Разблокировать»; у папок «Терминал здесь от администратора» и «Показать или скрыть скрытые файлы»; на рабочем столе подменю «Domain OS» (перезапуск проводника, закрытие не отвечающих программ, открытие Toolbox). Для пользователя (HKCU\Software\Classes), только ключи с именами DomainOS.*, без окна консоли. Откат удаляет все добавленные ключи (Set-ContextMenu.ps1 -Restore).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Сам запуск скрипта не проверяется: скрипт завершает установку с ошибкой, если не смог сделать свою работу (код выхода не 0), причина пишется в `%ProgramData%\Domain OS\Logs\install.log`. Проверка показывает строки FAILED последней установки.

## Как вернуть

Undo Domain OS возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше).

## Источник

Файл задач `playbook/Configuration/Tasks/interface.yml` (Interface), строка 69. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
