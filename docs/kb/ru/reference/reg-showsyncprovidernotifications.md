---
id: "reg-showsyncprovidernotifications"
title: "ShowSyncProviderNotifications (Advanced)"
section: "reference"
area: "privacy"
order: 610
summary: "С 2.5.7: нет уведомлений учётной записи в Пуске (напоминания Microsoft 365, OneDrive и резервного копирования) и нет рекламы OneDrive / Microsoft 365 в проводнике (переключатели в Параметры > Персонализация > Пуск и в..."
sources: ["playbook/Configuration/Tasks/privacy.yml:120", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `ShowSyncProviderNotifications` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:120](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L120) |

## Зачем

С 2.5.7: нет уведомлений учётной записи в Пуске (напоминания Microsoft 365, OneDrive и резервного копирования) и нет рекламы OneDrive / Microsoft 365 в проводнике (переключатели в Параметры > Персонализация > Пуск и в параметрах проводника). Пишется для каждой учётной записи и профиля по умолчанию. Некоторые сборки переписывают эти значения проводника после входа, поэтому проверка только предупреждает.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = WARN, не FAIL: на некоторых сборках Windows не даёт записать это или переписывает его сама; установка не останавливается.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 120. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
