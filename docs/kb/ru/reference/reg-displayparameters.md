---
id: "reg-displayparameters"
title: "DisplayParameters (CrashControl)"
section: "reference"
area: "interface"
order: 200
summary: "Синий экран показывает код остановки и параметры: это помогает найти упавший драйвер, когда вы просите помощи."
sources: ["playbook/Configuration/Tasks/interface.yml:59", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `DisplayParameters` в ключе `HKLM\SYSTEM\CurrentControlSet\Control\CrashControl`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [interface.yml:59](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/interface.yml#L59) |

## Зачем

Синий экран показывает код остановки и параметры: это помогает найти упавший драйвер, когда вы просите помощи.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/interface.yml` (Interface), строка 59. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
