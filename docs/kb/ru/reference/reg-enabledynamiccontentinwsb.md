---
id: "reg-enabledynamiccontentinwsb"
title: "EnableDynamicContentInWSB (Windows Search)"
section: "reference"
area: "privacy"
order: 830
summary: "С 2.5.7: нет «основных моментов поиска» (картинка дня, события) в поиске Пуска (политика Search/AllowSearchHighlights), нет онлайн-советов и рекламных карточек в Параметрах (политика Settings/AllowOnlineTips)."
sources: ["playbook/Configuration/Tasks/privacy.yml:146", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `EnableDynamicContentInWSB` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:146](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L146) |

## Зачем

С 2.5.7: нет «основных моментов поиска» (картинка дня, события) в поиске Пуска (политика Search/AllowSearchHighlights), нет онлайн-советов и рекламных карточек в Параметрах (политика Settings/AllowOnlineTips).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 146. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
