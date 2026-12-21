---
id: "reg-disablepca"
title: "DisablePCA (AppCompat)"
section: "reference"
area: "services"
order: 290
summary: "Помощник по совместимости программ выключен полностью: если служба запустится хоть раз (например, после обновления), она снова включает свою задачу, поэтому задаётся и политика."
sources: ["playbook/Configuration/Tasks/services-extended.yml:13", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `DisablePCA` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\AppCompat`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [services-extended.yml:13](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services-extended.yml#L13) |

## Зачем

Помощник по совместимости программ выключен полностью: если служба запустится хоть раз (например, после обновления), она снова включает свою задачу, поэтому задаётся и политика. Сам механизм совместимости (исправления для старых игр) не выключается.

Раздел файла: Службы отчётов об ошибках и телеметрии.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/services-extended.yml` (More services off), строка 13. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
