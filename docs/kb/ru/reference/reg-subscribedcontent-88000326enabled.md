---
id: "reg-subscribedcontent-88000326enabled"
title: "SubscribedContent-88000326Enabled (ContentDeliveryManager)"
section: "reference"
area: "apps"
order: 700
summary: "Реклама, которую доставляет Windows (предлагаемые приложения, советы, предложения в Пуске, Параметрах и на экране блокировки): отключена всегда с 2.5.16, раньше только вместе с опцией удаления приложений."
sources: ["playbook/Configuration/Tasks/apps.yml:97", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `SubscribedContent-88000326Enabled` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [apps.yml:97](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/apps.yml#L97) |

## Зачем

Реклама, которую доставляет Windows (предлагаемые приложения, советы, предложения в Пуске, Параметрах и на экране блокировки): отключена всегда с 2.5.16, раньше только вместе с опцией удаления приложений. Три значения, которые современная Windows не читает (SilentInstalledAppsEnabled, PreInstalledAppsEverEnabled, OemPreInstalledAppsEnabled), убраны. Windows сама переписывает ContentDeliveryManager вскоре после входа и может сбросить эти значения (замечено на 26H2: записано, через 30 с пропало), поэтому проверка о них предупреждает, а не останавливает установку.

Раздел файла: Базовый список: ничего из этого не нужно играм, драйверам и античитам.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = WARN, не FAIL: на некоторых сборках Windows не даёт записать это или переписывает его сама; установка не останавливается.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/apps.yml` (Preinstalled apps), строка 97. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
