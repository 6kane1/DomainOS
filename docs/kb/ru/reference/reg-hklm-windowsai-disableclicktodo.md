---
id: "reg-hklm-windowsai-disableclicktodo"
title: "DisableClickToDo (WindowsAI)"
section: "reference"
area: "privacy"
order: 520
summary: "Click to Do (действия ИИ с тем, что на экране; читает экран в фоне) остаётся выключенным."
sources: ["playbook/Configuration/Tasks/privacy.yml:99", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `DisableClickToDo` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsAI`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [privacy.yml:99](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L99) |

## Зачем

Click to Do (действия ИИ с тем, что на экране; читает экран в фоне) остаётся выключенным.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 99. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
