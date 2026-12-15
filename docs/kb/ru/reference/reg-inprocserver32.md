---
id: "reg-inprocserver32"
title: "Значение по умолчанию ключа InprocServer32"
section: "reference"
area: "interface"
order: 210
summary: "Контекстное меню: полное меню открывается сразу (7-Zip, «Открыть с помощью», «Отправить» и остальное), без «Показать дополнительные параметры», как в Windows 10."
sources: ["playbook/Configuration/Tasks/interface.yml:64", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `(по умолчанию)` в ключе `HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| (empty) (REG_SZ) | всегда | все | [interface.yml:64](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/interface.yml#L64) |

## Зачем

Контекстное меню: полное меню открывается сразу (7-Zip, «Открыть с помощью», «Отправить» и остальное), без «Показать дополнительные параметры», как в Windows 10. Откат удаляет переключатель и возвращает меню Windows 11. Действует после перезагрузки в конце установки.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/interface.yml` (Interface), строка 64. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
