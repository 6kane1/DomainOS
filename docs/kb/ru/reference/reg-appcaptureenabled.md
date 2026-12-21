---
id: "reg-appcaptureenabled"
title: "AppCaptureEnabled (GameDVR)"
section: "reference"
area: "gaming"
order: 20
summary: "Запись выключена: фоновая запись последних минут (Game DVR), запись вручную, запись звука, курсора и микрофона."
sources: ["playbook/Configuration/Tasks/gaming.yml:9", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `AppCaptureEnabled` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [gaming.yml:9](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/gaming.yml#L9) |

## Зачем

Запись выключена: фоновая запись последних минут (Game DVR), запись вручную, запись звука, курсора и микрофона. Политика выключает запись и трансляции для всех учётных записей.

Раздел файла: Запись и Game Bar выключены (с 1.6.8); игровой режим остаётся включённым.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/gaming.yml` (Gaming settings), строка 9. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
