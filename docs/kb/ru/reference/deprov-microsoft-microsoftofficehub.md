---
id: "deprov-microsoft-microsoftofficehub"
title: "Метка «не ставить снова»: Microsoft.MicrosoftOfficeHub"
section: "reference"
area: "apps"
order: 400
summary: "Удалённые приложения остаются удалёнными после обновления компонентов (например, 25H2 на 26H2): Windows не подготавливает пакет снова, если его семейство записано в Deprovisioned."
sources: ["playbook/Configuration/Tasks/apps.yml:57", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Ключ реестра `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\Deprovisioned\Microsoft.MicrosoftOfficeHub_8wekyb3d8bbwe`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| ключ создаётся | всегда | все | [apps.yml:57](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/apps.yml#L57) |

## Зачем

Удалённые приложения остаются удалёнными после обновления компонентов (например, 25H2 на 26H2): Windows не подготавливает пакет снова, если его семейство записано в Deprovisioned. Откат удаляет эти ключи, и Store снова может поставить приложения. Spotify не удаляется (его ставят специально; его реклама в Пуске уходит вместе с чистыми закреплениями). «Советы», Cortana, «Карты» и «Мобильные устройства» (Cross Device) оставлены с 2.2.7; метка, которая была до Domain OS, считается вашей и не трогается.

Раздел файла: Базовый список: ничего из этого не нужно играм, драйверам и античитам.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) проверяет, есть ли ключ. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Undo удаляет эту метку, после чего Store снова может поставить приложение.

## Источник

Файл задач `playbook/Configuration/Tasks/apps.yml` (Preinstalled apps), строка 57. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
