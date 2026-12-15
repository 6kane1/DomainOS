---
id: "reg-httpacceptlanguageoptout"
title: "HttpAcceptLanguageOptOut (User Profile)"
section: "reference"
area: "privacy"
order: 310
summary: "С 2.5.11 сайты не получают от Windows список ваших языков (Microsoft Learn, «Управление подключениями компонентов Windows», п."
sources: ["playbook/Configuration/Tasks/privacy.yml:62", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `HttpAcceptLanguageOptOut` в ключе `HKCU\Control Panel\International\User Profile`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [privacy.yml:62](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L62) |

## Зачем

С 2.5.11 сайты не получают от Windows список ваших языков (Microsoft Learn, «Управление подключениями компонентов Windows», п. 18.1; в Параметрах это переключатель «Разрешить веб-сайтам показывать местный контент»). Сайт тогда может открыться на другом языке. Переключатель можно включить обратно; проверка тогда только предупреждает.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = WARN, не FAIL: на некоторых сборках Windows не даёт записать это или переписывает его сама; установка не останавливается.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 62. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
