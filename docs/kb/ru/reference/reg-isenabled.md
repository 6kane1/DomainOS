---
id: "reg-isenabled"
title: "IsEnabled (Advanced)"
section: "reference"
area: "interface"
order: 80
summary: "Cross Device Resume выключен (продолжение на ПК того, что начато на телефоне), с 2.2.6."
sources: ["playbook/Configuration/Tasks/interface.yml:21", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `IsEnabled` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [interface.yml:21](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/interface.yml#L21) |

## Зачем

Cross Device Resume выключен (продолжение на ПК того, что начато на телефоне), с 2.2.6.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/interface.yml` (Interface), строка 21. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
