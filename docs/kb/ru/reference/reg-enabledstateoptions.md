---
id: "reg-enabledstateoptions"
title: "EnabledStateOptions (1387020943)"
section: "reference"
area: "interface"
order: 120
summary: "С 2.4.16: оболочка запускает CrossDeviceResume.exe независимо от настроек выше (замечено на ПК автора)."
sources: ["playbook/Configuration/Tasks/interface.yml:28", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `EnabledStateOptions` в ключе `HKLM\SYSTEM\CurrentControlSet\Control\FeatureManagement\Overrides\8\1387020943`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [interface.yml:28](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/interface.yml#L28) |

## Зачем

С 2.4.16: оболочка запускает CrossDeviceResume.exe независимо от настроек выше (замечено на ПК автора). Собственный переключатель функции Windows (функция 56517033) не даёт ему запускаться. Откат удаляет эти значения, и возвращается значение Windows по умолчанию. Действует после перезагрузки.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/interface.yml` (Interface), строка 28. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
