---
id: "task-microsoft-compatibility-appraiser-exp"
title: "Задача Microsoft Compatibility Appraiser Exp"
section: "reference"
area: "privacy"
order: 450
summary: "Сбор данных по расписанию."
sources: ["playbook/Configuration/Tasks/privacy.yml:81", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Задача планировщика `\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser Exp`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| отключить | всегда | все | [privacy.yml:81](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L81) |

## Зачем

Сбор данных по расписанию. Оценщик совместимости (Compatibility Appraiser) известен долгими всплесками нагрузки на диск и процессор.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает состояние задачи. Расхождение = FAIL; сразу после установки оно останавливает установку. Если службы или задачи нет в этой сборке Windows, результат SKIP.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 81. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
