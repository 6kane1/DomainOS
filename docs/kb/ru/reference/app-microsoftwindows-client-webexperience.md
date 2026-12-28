---
id: "app-microsoftwindows-client-webexperience"
title: "Приложение MicrosoftWindows.Client.WebExperience"
section: "reference"
area: "apps"
order: 180
summary: "Виджеты."
sources: ["playbook/Configuration/Tasks/apps.yml:25", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Пакет приложения (Appx) `MicrosoftWindows.Client.WebExperience*`: все пакеты семейства, у всех учётных записей и в образе для новых.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| удалить для всех учётных записей и для новых | `apps-basic` | все | [apps.yml:25](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/apps.yml#L25) |

## Зачем

Базовый список: ничего из этого не нужно играм, драйверам и античитам.

Виджеты.

## Опция

Опция `apps-basic` «Убрать предустановленные приложения» в Domain OS Setup (включена по умолчанию). Убирает рекламные и редко нужные приложения у всех пользователей и из образа для новых. Store, Xbox, Edge, Калькулятор и Блокнот остаются.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) смотрит установленные и подготовленные для новых учётных записей пакеты семейства. Расхождение = FAIL; сразу после установки оно останавливает установку. Позже: приложение, установленное снова (вами или обновлением Windows), = INFO; снова подготовленное для новых учётных записей = WARN.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) не ставит удалённые приложения сам: он показывает их список, а вы ставите нужные из Microsoft Store (сам Store возвращается автоматически). Только эту опцию: снимите её в Domain OS Setup (раздел «Установка») и нажмите «Применить»; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/apps.yml` (Preinstalled apps), строка 25. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
