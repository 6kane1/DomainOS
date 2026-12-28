---
id: "reg-disableaccountnotifications"
title: "DisableAccountNotifications (AccountNotifications)"
section: "reference"
area: "privacy"
order: 880
summary: "С 2.5.16: напоминания об учётной записи отключены политикой (Notifications/DisableAccountNotifications), нет уведомлений «Рекомендуемое» и предложений отключить уведомления других программ."
sources: ["playbook/Configuration/Tasks/privacy.yml:160", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `DisableAccountNotifications` в ключе `HKCU\SOFTWARE\Policies\Microsoft\Windows\CurrentVersion\AccountNotifications`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [privacy.yml:160](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L160) |

## Зачем

С 2.5.16: напоминания об учётной записи отключены политикой (Notifications/DisableAccountNotifications), нет уведомлений «Рекомендуемое» и предложений отключить уведомления других программ.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 160. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
