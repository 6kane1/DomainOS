---
id: "reg-start-irisrecommendations"
title: "Start_IrisRecommendations (Advanced)"
section: "reference"
area: "privacy"
order: 540
summary: "Подсказки и реклама в Пуске, Параметрах, на экране блокировки и в уведомлениях выключены."
sources: ["playbook/Configuration/Tasks/privacy.yml:103", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `Start_IrisRecommendations` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:103](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L103) |

## Зачем

Подсказки и реклама в Пуске, Параметрах, на экране блокировки и в уведомлениях выключены.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 103. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
