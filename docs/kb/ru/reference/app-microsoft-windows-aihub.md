---
id: "app-microsoft-windows-aihub"
title: "Приложение Microsoft.Windows.AIHub"
section: "reference"
area: "apps"
order: 270
summary: "AI Hub (витрина функций Copilot+ в 25H2/26H2)."
sources: ["playbook/Configuration/Tasks/apps.yml:37", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Пакет приложения (Appx) `Microsoft.Windows.AIHub*`: все пакеты семейства, у всех учётных записей и в образе для новых.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| удалить для всех учётных записей и для новых | всегда | все | [apps.yml:37](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/apps.yml#L37) |

## Зачем

Copilot и витрина ИИ удаляются всегда, при любых опциях (с 2.5.16). Откат перечисляет их.

AI Hub (витрина функций Copilot+ в 25H2/26H2).

Раздел файла: Базовый список: ничего из этого не нужно играм, драйверам и античитам.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) смотрит установленные и подготовленные для новых учётных записей пакеты семейства. Расхождение = FAIL; сразу после установки оно останавливает установку. Позже: приложение, установленное снова (вами или обновлением Windows), = INFO; снова подготовленное для новых учётных записей = WARN.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) не ставит удалённые приложения сам: он показывает их список, а вы ставите нужные из Microsoft Store (сам Store возвращается автоматически).

## Источник

Файл задач `playbook/Configuration/Tasks/apps.yml` (Preinstalled apps), строка 37. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
