---
id: "reg-subscribedcontent-88000325enabled"
title: "SubscribedContent-88000325Enabled (ContentDeliveryManager)"
section: "reference"
area: "apps"
order: 720
summary: "Windows молча ставит «предлагаемые» приложения каждому пользователю: это выключено."
sources: ["playbook/Configuration/Tasks/apps.yml:96", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `SubscribedContent-88000325Enabled` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | `apps-basic` | все | [apps.yml:96](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/apps.yml#L96) |

## Зачем

Windows молча ставит «предлагаемые» приложения каждому пользователю: это выключено. Windows сама переписывает ContentDeliveryManager вскоре после входа и может сбросить эти значения (замечено на 26H2: записано, через 30 с пропало), поэтому проверка о них предупреждает, а не останавливает установку.

Раздел файла: Базовый список: ничего из этого не нужно играм, драйверам и античитам.

## Опция

Опция `apps-basic` «Remove preinstalled apps (news, Teams, Copilot, ...)» (Убрать предустановленные приложения) в AME Wizard (включена по умолчанию). Убирает рекламные и редко нужные приложения у всех пользователей и из образа для новых. Store, Xbox, Edge, Калькулятор и Блокнот остаются.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает значение. Расхождение = WARN, не FAIL: на некоторых сборках Windows не даёт записать это или переписывает его сама; установка не останавливается.

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением. Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/apps.yml` (Preinstalled apps), строка 96. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
