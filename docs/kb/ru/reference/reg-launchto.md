---
id: "reg-launchto"
title: "LaunchTo (Advanced)"
section: "reference"
area: "interface"
order: 20
summary: "Проводник открывается на «Этот компьютер»."
sources: ["playbook/Configuration/Tasks/interface.yml:8", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `LaunchTo` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [interface.yml:8](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/interface.yml#L8) |

## Зачем

Проводник открывается на «Этот компьютер».

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/interface.yml` (Interface), строка 8. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
