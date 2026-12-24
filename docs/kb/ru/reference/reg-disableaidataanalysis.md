---
id: "reg-disableaidataanalysis"
title: "DisableAIDataAnalysis (WindowsAI)"
section: "reference"
area: "privacy"
order: 660
summary: "Recall (снимки экрана) остаётся выключенным."
sources: ["playbook/Configuration/Tasks/privacy.yml:115", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `DisableAIDataAnalysis` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsAI`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [privacy.yml:115](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L115) |

## Зачем

Recall (снимки экрана) остаётся выключенным.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 115. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
