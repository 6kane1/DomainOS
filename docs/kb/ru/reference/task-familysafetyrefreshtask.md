---
id: "task-familysafetyrefreshtask"
title: "Задача FamilySafetyRefreshTask"
section: "reference"
area: "services"
order: 30
summary: "Родительский контроль: приложение Family удалено, его задачам нечего делать."
sources: ["playbook/Configuration/Tasks/services.yml:10", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Задача планировщика `\Microsoft\Windows\Shell\FamilySafetyRefreshTask`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| отключить | `svc-basic` | все | [services.yml:10](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services.yml#L10) |

## Зачем

Родительский контроль: приложение Family удалено, его задачам нечего делать.

Раздел файла: Базовый набор (опция svc-basic, включена по умолчанию).

## Опция

Опция `svc-basic` «Лишние фоновые задачи» в Domain OS Setup (включена по умолчанию). Выключает задачи сбора данных и лишние фоновые службы, Edge больше не работает в фоне после закрытия. SysMain и всё нужное для игр остаётся.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает состояние задачи. Расхождение = FAIL; сразу после установки оно останавливает установку. Если службы или задачи нет в этой сборке Windows, результат SKIP.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением. Только эту опцию: снимите её в Domain OS Setup (раздел «Установка») и нажмите «Применить»; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/services.yml` (Services and background work), строка 10. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
