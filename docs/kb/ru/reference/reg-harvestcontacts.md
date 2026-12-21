---
id: "reg-harvestcontacts"
title: "HarvestContacts (TrainedDataStore)"
section: "reference"
area: "privacy"
order: 200
summary: "Ввод, рукописный ввод и речь: Windows не учится на том, что вы печатаете и пишете, онлайн-распознавание речи выключено, образцы почерка и отчёты об ошибках не отправляются."
sources: ["playbook/Configuration/Tasks/privacy.yml:41", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `HarvestContacts` в ключе `HKCU\Software\Microsoft\InputPersonalization\TrainedDataStore`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:41](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L41) |

## Зачем

Ввод, рукописный ввод и речь: Windows не учится на том, что вы печатаете и пишете, онлайн-распознавание речи выключено, образцы почерка и отчёты об ошибках не отправляются.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 41. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
