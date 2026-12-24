---
id: "reg-spotlightexperiencesandrecommendationsenabled"
title: "SpotlightExperiencesAndRecommendationsEnabled (Edge)"
section: "reference"
area: "privacy"
order: 290
summary: "С 2.5.11 (документированные политики Edge): данные о просмотре не отправляются для персонализации рекламы и новостей, то, что вводится в другие поисковики, не собирается, нет предложений и советов о сервисах Microsoft..."
sources: ["playbook/Configuration/Tasks/privacy.yml:56", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `SpotlightExperiencesAndRecommendationsEnabled` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Edge`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:56](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L56) |

## Зачем

С 2.5.11 (документированные политики Edge): данные о просмотре не отправляются для персонализации рекламы и новостей, то, что вводится в другие поисковики, не собирается, нет предложений и советов о сервисах Microsoft (меняющийся фон новой вкладки с подписями тоже убирается).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 56. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
