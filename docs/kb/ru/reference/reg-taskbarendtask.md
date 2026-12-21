---
id: "reg-taskbarendtask"
title: "TaskbarEndTask (TaskbarDeveloperSettings)"
section: "reference"
area: "interface"
order: 190
summary: "«Завершить задачу» в контекстном меню панели задач (Параметры > Система > Для разработчиков): зависшая игра закрывается в два щелчка."
sources: ["playbook/Configuration/Tasks/interface.yml:57", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `TaskbarEndTask` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDeveloperSettings`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [interface.yml:57](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/interface.yml#L57) |

## Зачем

«Завершить задачу» в контекстном меню панели задач (Параметры > Система > Для разработчиков): зависшая игра закрывается в два щелчка.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/interface.yml` (Interface), строка 57. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
