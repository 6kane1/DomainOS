---
id: "task-microsoft-windows-diskdiagnosticdatacollector"
title: "Задача Microsoft-Windows-DiskDiagnosticDataCollector"
section: "reference"
area: "privacy"
order: 380
summary: "Документированные политики «Отключить телеметрию приложений» и «Отключить сборщик инвентаризации»."
sources: ["playbook/Configuration/Tasks/privacy.yml:74", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Задача планировщика `\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| отключить | всегда | все | [privacy.yml:74](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L74) |

## Зачем

Документированные политики «Отключить телеметрию приложений» и «Отключить сборщик инвентаризации». Сам механизм совместимости остаётся включённым: старым играм нужны его исправления.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает состояние задачи. Расхождение = FAIL; сразу после установки оно останавливает установку. Если службы или задачи нет в этой сборке Windows, результат SKIP.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 74. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
