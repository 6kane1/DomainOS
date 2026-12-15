---
id: "task-microsoft-compatibility-appraiser"
title: "Задача Microsoft Compatibility Appraiser"
section: "reference"
area: "privacy"
order: 320
summary: "Сбор данных по расписанию."
sources: ["playbook/Configuration/Tasks/privacy.yml:65", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Задача планировщика `\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| отключить | всегда | все | [privacy.yml:65](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L65) |

## Зачем

Сбор данных по расписанию. Оценщик совместимости (Compatibility Appraiser) известен долгими всплесками нагрузки на диск и процессор.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает состояние задачи. Расхождение = FAIL; сразу после установки оно останавливает установку. Если службы или задачи нет в этой сборке Windows, результат SKIP.

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 65. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
