---
id: "reg-showcopilotbutton"
title: "ShowCopilotButton (Advanced)"
section: "reference"
area: "privacy"
order: 760
summary: "Windows на некоторых сборках переписывает часть значений Explorer\\Advanced после входа."
sources: ["playbook/Configuration/Tasks/privacy.yml:131", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `ShowCopilotButton` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:131](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L131) |

## Зачем

Windows на некоторых сборках переписывает часть значений Explorer\Advanced после входа.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = WARN, не FAIL: на некоторых сборках Windows не даёт записать это или переписывает его сама; установка не останавливается.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 131. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
