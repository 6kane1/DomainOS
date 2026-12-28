---
id: "reg-disableonesettingsdownloads"
title: "DisableOneSettingsDownloads (DataCollection)"
section: "reference"
area: "privacy"
order: 90
summary: "Остальные документированные политики раздела «Сбор данных и предварительные сборки», работающие в Home и Pro: без запросов отзывов, без сбора дополнительных журналов и аварийных дампов для отправки, без загрузки диагн..."
sources: ["playbook/Configuration/Tasks/privacy.yml:26", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `DisableOneSettingsDownloads` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [privacy.yml:26](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L26) |

## Зачем

Остальные документированные политики раздела «Сбор данных и предварительные сборки», работающие в Home и Pro: без запросов отзывов, без сбора дополнительных журналов и аварийных дампов для отправки, без загрузки диагностической конфигурации (OneSettings), без уведомления о смене уровня.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 26. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
