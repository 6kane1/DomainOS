---
id: "reg-advertisinginfo-enabled"
title: "Enabled (AdvertisingInfo)"
section: "reference"
area: "privacy"
order: 450
summary: "Рекламный идентификатор и «персонализированные возможности» на основе диагностических данных выключены."
sources: ["playbook/Configuration/Tasks/privacy.yml:86", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `Enabled` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:86](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L86) |

## Зачем

Рекламный идентификатор и «персонализированные возможности» на основе диагностических данных выключены.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 86. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
