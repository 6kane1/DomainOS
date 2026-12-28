---
id: "reg-standardprofile-disablenotifications"
title: "DisableNotifications (StandardProfile)"
section: "reference"
area: "privacy"
order: 540
summary: "Брандмауэр Windows остаётся включённым для частного (Standard) и общего профилей; выключены только его уведомления (с 2.2.6)."
sources: ["playbook/Configuration/Tasks/privacy.yml:94", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `DisableNotifications` в ключе `HKLM\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\StandardProfile`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [privacy.yml:94](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L94) |

## Зачем

Брандмауэр Windows остаётся включённым для частного (Standard) и общего профилей; выключены только его уведомления (с 2.2.6). До 2.5.10 значения писались в ControlSet001, а это не на каждом ПК используемый набор.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 94. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
