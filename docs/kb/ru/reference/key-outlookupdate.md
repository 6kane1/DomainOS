---
id: "key-outlookupdate"
title: "Ключ OutlookUpdate (удаляется)"
section: "reference"
area: "apps"
order: 560
summary: "Центр обновления вернул бы Dev Home и новый Outlook: эти два ключа и есть его список дел для этого (запись Cross Device с 2.2.7 остаётся: приложение оставлено и обновляется через неё)."
sources: ["playbook/Configuration/Tasks/apps.yml:76", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Ключ реестра `HKLM\SOFTWARE\Microsoft\WindowsUpdate\Orchestrator\UScheduler_Oobe\OutlookUpdate`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| ключ удаляется | `apps-basic` | все | [apps.yml:76](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/apps.yml#L76) |

## Зачем

Центр обновления вернул бы Dev Home и новый Outlook: эти два ключа и есть его список дел для этого (запись Cross Device с 2.2.7 остаётся: приложение оставлено и обновляется через неё). Ключи удаляются без сохранения: откат не создаёт их снова (Windows запишет их сама со следующим обновлением компонентов).

Раздел файла: Базовый список: ничего из этого не нужно играм, драйверам и античитам.

## Опция

Опция `apps-basic` «Remove preinstalled apps (news, Teams, Copilot, ...)» (Убрать предустановленные приложения) в AME Wizard (включена по умолчанию). Убирает рекламные и редко нужные приложения у всех пользователей и из образа для новых. Store, Xbox, Edge, Калькулятор и Блокнот остаются.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) проверяет, есть ли ключ. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Не сохраняется и не возвращается Undo: Windows сама создаёт этот ключ снова со следующим обновлением компонентов. Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/apps.yml` (Preinstalled apps), строка 76. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
