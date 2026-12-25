---
id: "reg-disablewidgetsonlockscreen"
title: "DisableWidgetsOnLockScreen (Dsh)"
section: "reference"
area: "privacy"
order: 920
summary: "У виджетов на экране блокировки своя политика (с 2.5.16)."
sources: ["playbook/Configuration/Tasks/privacy.yml:170", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `DisableWidgetsOnLockScreen` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Dsh`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [privacy.yml:170](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L170) |

## Зачем

У виджетов на экране блокировки своя политика (с 2.5.16).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = WARN, не FAIL: на некоторых сборках Windows не даёт записать это или переписывает его сама; установка не останавливается.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 170. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
