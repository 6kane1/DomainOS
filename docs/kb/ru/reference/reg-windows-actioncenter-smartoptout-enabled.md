---
id: "reg-windows-actioncenter-smartoptout-enabled"
title: "Enabled (Windows.ActionCenter.SmartOptOut)"
section: "reference"
area: "privacy"
order: 900
summary: "Можно включить обратно: Параметры > Система > Уведомления."
sources: ["playbook/Configuration/Tasks/privacy.yml:164", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `Enabled` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.ActionCenter.SmartOptOut`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:164](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L164) |

## Зачем

Можно включить обратно: Параметры > Система > Уведомления.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = WARN, не FAIL: на некоторых сборках Windows не даёт записать это или переписывает его сама; установка не останавливается.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 164. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
