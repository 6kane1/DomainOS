---
id: "reg-scoobesystemsettingenabled"
title: "ScoobeSystemSettingEnabled (UserProfileEngagement)"
section: "reference"
area: "privacy"
order: 810
summary: "Windows на некоторых сборках переписывает часть значений Explorer\\Advanced после входа."
sources: ["playbook/Configuration/Tasks/privacy.yml:141", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `ScoobeSystemSettingEnabled` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:141](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L141) |

## Зачем

Windows на некоторых сборках переписывает часть значений Explorer\Advanced после входа.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 141. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
