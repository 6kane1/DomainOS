---
id: "task-sqm-tasks"
title: "Задача Sqm-Tasks"
section: "reference"
area: "services"
order: 50
summary: "Ещё сбор данных по расписанию."
sources: ["playbook/Configuration/Tasks/services.yml:13", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Задача планировщика `\Microsoft\Windows\PI\Sqm-Tasks`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| отключить | `svc-basic` | все | [services.yml:13](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services.yml#L13) |

## Зачем

Ещё сбор данных по расписанию.

Раздел файла: Базовый набор (опция svc-basic, включена по умолчанию).

## Опция

Опция `svc-basic` «Unused jobs off, Edge does not stay in the background» (Лишние фоновые задачи) в AME Wizard (включена по умолчанию). Выключает задачи сбора данных и лишние фоновые службы, Edge больше не работает в фоне после закрытия. SysMain и всё нужное для игр остаётся.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает состояние задачи. Расхождение = FAIL; сразу после установки оно останавливает установку. Если службы или задачи нет в этой сборке Windows, результат SKIP.

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением. Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/services.yml` (Services and background work), строка 13. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
