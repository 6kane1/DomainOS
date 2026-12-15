---
id: "reg-disablesearchboxsuggestions"
title: "DisableSearchBoxSuggestions (Explorer)"
section: "reference"
area: "privacy"
order: 560
summary: "Поиск в меню Пуск ищет только на ПК, без Bing."
sources: ["playbook/Configuration/Tasks/privacy.yml:106", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `DisableSearchBoxSuggestions` в ключе `HKCU\Software\Policies\Microsoft\Windows\Explorer`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [privacy.yml:106](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L106) |

## Зачем

Поиск в меню Пуск ищет только на ПК, без Bing.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 106. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
