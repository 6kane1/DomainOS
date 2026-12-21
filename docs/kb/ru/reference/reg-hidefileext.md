---
id: "reg-hidefileext"
title: "HideFileExt (Advanced)"
section: "reference"
area: "interface"
order: 10
summary: "Расширения имён файлов показываются (видно, что «game.exe» это программа, а «photo.jpg.exe» не фотография)."
sources: ["playbook/Configuration/Tasks/interface.yml:6", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `HideFileExt` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [interface.yml:6](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/interface.yml#L6) |

## Зачем

Расширения имён файлов показываются (видно, что «game.exe» это программа, а «photo.jpg.exe» не фотография).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/interface.yml` (Interface), строка 6. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
