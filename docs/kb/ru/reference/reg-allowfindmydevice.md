---
id: "reg-allowfindmydevice"
title: "AllowFindMyDevice (FindMyDevice)"
section: "reference"
area: "privacy"
order: 650
summary: "«Поиск устройства» выключен (политика Experience/AllowFindMyDevice, с 2.5.7): ПК не сообщает своё местоположение в учётную запись Microsoft."
sources: ["playbook/Configuration/Tasks/privacy.yml:113", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `AllowFindMyDevice` в ключе `HKLM\SOFTWARE\Policies\Microsoft\FindMyDevice`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:113](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L113) |

## Зачем

«Поиск устройства» выключен (политика Experience/AllowFindMyDevice, с 2.5.7): ПК не сообщает своё местоположение в учётную запись Microsoft. На настольном ПК бесполезен.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 113. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
