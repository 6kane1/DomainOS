---
id: "reg-hiderecommendedpersonalizedsites"
title: "HideRecommendedPersonalizedSites (Explorer)"
section: "reference"
area: "privacy"
order: 780
summary: "С 2.5.16: в Пуске нет раздела «Рекомендуем» (сайты, новые приложения; вместе с ним пропадают недавние файлы), и Пуск не запоминает, какие программы вы запускали (вместе с этим пропадает список часто используемых)."
sources: ["playbook/Configuration/Tasks/privacy.yml:137", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `HideRecommendedPersonalizedSites` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\Explorer`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [privacy.yml:137](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L137) |

## Зачем

С 2.5.16: в Пуске нет раздела «Рекомендуем» (сайты, новые приложения; вместе с ним пропадают недавние файлы), и Пуск не запоминает, какие программы вы запускали (вместе с этим пропадает список часто используемых).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 137. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
