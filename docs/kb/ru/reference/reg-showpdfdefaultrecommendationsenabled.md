---
id: "reg-showpdfdefaultrecommendationsenabled"
title: "ShowPDFDefaultRecommendationsEnabled (Edge)"
section: "reference"
area: "privacy"
order: 340
summary: "С 2.5.16 (документированные политики Edge): нет ленты новостей и готовых плиток сайтов на новой вкладке, нет Microsoft Rewards, нет просьб сделать Edge основным браузером или просмотрщиком PDF, нет кнопок Acrobat, Ins..."
sources: ["playbook/Configuration/Tasks/privacy.yml:63", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `ShowPDFDefaultRecommendationsEnabled` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Edge`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:63](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L63) |

## Зачем

С 2.5.16 (документированные политики Edge): нет ленты новостей и готовых плиток сайтов на новой вкладке, нет Microsoft Rewards, нет просьб сделать Edge основным браузером или просмотрщиком PDF, нет кнопок Acrobat, Insider и отзывов.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 63. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
