---
id: "reg-aitenable"
title: "AITEnable (AppCompat)"
section: "reference"
area: "privacy"
order: 350
summary: "Документированные политики «Отключить телеметрию приложений» и «Отключить сборщик инвентаризации»."
sources: ["playbook/Configuration/Tasks/privacy.yml:71", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `AITEnable` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\AppCompat`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:71](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L71) |

## Зачем

Документированные политики «Отключить телеметрию приложений» и «Отключить сборщик инвентаризации». Сам механизм совместимости остаётся включённым: старым играм нужны его исправления.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 71. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
