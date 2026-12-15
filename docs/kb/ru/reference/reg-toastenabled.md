---
id: "reg-toastenabled"
title: "ToastEnabled (PushNotifications)"
section: "reference"
area: "interface"
order: 170
summary: "Уведомления выключены (Параметры > Система > Уведомления, главный переключатель): без всплывающих окон и звуков поверх игры."
sources: ["playbook/Configuration/Tasks/interface.yml:44", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `ToastEnabled` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\PushNotifications`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | `ui-no-notifications` | все | [interface.yml:44](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/interface.yml#L44) |

## Зачем

Уведомления выключены (Параметры > Система > Уведомления, главный переключатель): без всплывающих окон и звуков поверх игры. Defender продолжает защищать, его состояние видно в «Безопасности Windows». Переключатель можно включить в Параметрах в любой момент.

## Опция

Опция `ui-no-notifications` «Turn off all notifications» (Выключить все уведомления) в AME Wizard (выключена по умолчанию). Выключает уведомления и центр уведомлений целиком. Сообщения из Discord и браузера тоже не будут всплывать.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением. Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/interface.yml` (Interface), строка 44. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
