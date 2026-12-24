---
id: "reg-settingspagevisibility"
title: "SettingsPageVisibility (Explorer)"
section: "reference"
area: "privacy"
order: 850
summary: "С 2.5.7 главная страница Параметров (карточки Game Pass, Microsoft 365 и OneDrive) скрыта; Параметры открываются на разделе «Система»."
sources: ["playbook/Configuration/Tasks/privacy.yml:150", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `SettingsPageVisibility` в ключе `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `hide:home` (REG_SZ) | всегда | все | [privacy.yml:150](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L150) |

## Зачем

С 2.5.7 главная страница Параметров (карточки Game Pass, Microsoft 365 и OneDrive) скрыта; Параметры открываются на разделе «Система». Политика «Видимость страниц параметров» (одно значение на весь список; Domain OS не скрывает другие страницы).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 150. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
