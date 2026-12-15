---
id: "reg-registeredorganization"
title: "RegisteredOrganization (CurrentVersion)"
section: "reference"
area: "interface"
order: 240
summary: "Имя «Domain OS» (с 2.4.3): winver («Этот продукт лицензирован ..."
sources: ["playbook/Configuration/Tasks/interface.yml:83", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `RegisteredOrganization` в ключе `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `Domain OS` (REG_SZ) | всегда | все | [interface.yml:83](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/interface.yml#L83) |

## Зачем

Имя «Domain OS» (с 2.4.3): winver («Этот продукт лицензирован ... для:») показывает Domain OS как зарегистрированного владельца и организацию, а диск Windows в проводнике называется «Domain OS». Только внешний вид. Значения реестра сохраняются вместе со всеми остальными, откат их возвращает; метку диска сохраняет и возвращает Set-DriveLabel.ps1.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/interface.yml` (Interface), строка 83. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
