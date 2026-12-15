---
id: "app-microsoftcorporationii-microsoftfamily"
title: "Приложение MicrosoftCorporationII.MicrosoftFamily"
section: "reference"
area: "apps"
order: 180
summary: "Базовый список: ничего из этого не нужно играм, драйверам и античитам."
sources: ["playbook/Configuration/Tasks/apps.yml:23", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Пакет приложения (Appx) `MicrosoftCorporationII.MicrosoftFamily*`: все пакеты семейства, у всех учётных записей и в образе для новых.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| удалить для всех учётных записей и для новых | `apps-basic` | все | [apps.yml:23](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/apps.yml#L23) |

## Зачем

Базовый список: ничего из этого не нужно играм, драйверам и античитам.

## Опция

Опция `apps-basic` «Remove preinstalled apps (news, Teams, Copilot, ...)» (Убрать предустановленные приложения) в AME Wizard (включена по умолчанию). Убирает рекламные и редко нужные приложения у всех пользователей и из образа для новых. Store, Xbox, Edge, Калькулятор и Блокнот остаются.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) смотрит установленные и подготовленные для новых учётных записей пакеты семейства. Расхождение = FAIL; сразу после установки оно останавливает установку. Позже: приложение, установленное снова (вами или обновлением Windows), = INFO; снова подготовленное для новых учётных записей = WARN.

## Как вернуть

Undo Domain OS (Пуск > Domain OS) не ставит удалённые приложения сами: он показывает их список, а вы ставите нужные из Microsoft Store (сам Store возвращается автоматически). Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/apps.yml` (Preinstalled apps), строка 23. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
