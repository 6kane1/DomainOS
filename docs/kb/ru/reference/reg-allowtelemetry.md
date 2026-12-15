---
id: "reg-allowtelemetry"
title: "AllowTelemetry (DataCollection)"
section: "reference"
area: "privacy"
order: 10
summary: "Диагностические данные переведены на уровень 0, самый низкий, который допускает политика (с 2.2.6)."
sources: ["playbook/Configuration/Tasks/privacy.yml:6", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `AllowTelemetry` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:6](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L6) |

## Зачем

Диагностические данные переведены на уровень 0, самый низкий, который допускает политика (с 2.2.6).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 6. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
