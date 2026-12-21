---
id: "reg-activationtype"
title: "ActivationType (Windows.Gaming.GameBar.PresenceServer.Internal.PresenceWriter)"
section: "reference"
area: "gaming"
order: 240
summary: "Модуль присутствия Game Bar запускается с каждой игрой даже при выключенном Game Bar; игровому режиму он не нужен."
sources: ["playbook/Configuration/Tasks/gaming.yml:95", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `ActivationType` в ключе `HKLM\SOFTWARE\Microsoft\WindowsRuntime\ActivatableClassId\Windows.Gaming.GameBar.PresenceServer.Internal.PresenceWriter`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [gaming.yml:95](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/gaming.yml#L95) |

## Зачем

Модуль присутствия Game Bar запускается с каждой игрой даже при выключенном Game Bar; игровому режиму он не нужен.

Раздел файла: Меньше фоновых прерываний (с 2.4.6; по документации Microsoft и открытым исследованиям).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/gaming.yml` (Gaming settings), строка 95. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
