---
id: "reg-publishuseractivities"
title: "PublishUserActivities (System)"
section: "reference"
area: "privacy"
order: 620
summary: "Журнал действий не собирается и не отправляется."
sources: ["playbook/Configuration/Tasks/privacy.yml:107", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `PublishUserActivities` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\System`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:107](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L107) |

## Зачем

Журнал действий не собирается и не отправляется.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 107. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
