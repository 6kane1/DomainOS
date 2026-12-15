---
id: "reg-letappsruninbackground"
title: "LetAppsRunInBackground (AppPrivacy)"
section: "reference"
area: "services"
order: 90
summary: "Приложения Store не работают в фоне (их живые плитки, синхронизация и уведомления останавливаются)."
sources: ["playbook/Configuration/Tasks/services.yml:33", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `LetAppsRunInBackground` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `2` (REG_DWORD) | `bg-apps` | все | [services.yml:33](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services.yml#L33) |

## Зачем

Приложения Store не работают в фоне (их живые плитки, синхронизация и уведомления останавливаются).

Раздел файла: Выбор пользователя (выключено по умолчанию): каждая опция отнимает реальную функцию.

## Опция

Опция `bg-apps` «Store apps do not run in the background» (Приложения Store не работают в фоне) в AME Wizard (выключена по умолчанию). Приложения из Store не работают, пока закрыты. Будильники, напоминания и уведомления таких приложений не придут.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением. Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/services.yml` (Services and background work), строка 33. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
