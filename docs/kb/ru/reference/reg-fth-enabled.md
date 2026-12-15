---
id: "reg-fth-enabled"
title: "Enabled (FTH)"
section: "reference"
area: "gaming"
order: 220
summary: "Отказоустойчивая куча (Fault Tolerant Heap) выключена: после повторных сбоев Windows молча даёт программе более медленную «безопасную» кучу (документация Microsoft)."
sources: ["playbook/Configuration/Tasks/gaming.yml:92", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `Enabled` в ключе `HKLM\SOFTWARE\Microsoft\FTH`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [gaming.yml:92](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/gaming.yml#L92) |

## Зачем

Отказоустойчивая куча (Fault Tolerant Heap) выключена: после повторных сбоев Windows молча даёт программе более медленную «безопасную» кучу (документация Microsoft). Уже выданные исправления кучи сбрасываются следующим шагом. Это не функция безопасности.

Раздел файла: Меньше фоновых прерываний (с 2.4.6; по документации Microsoft и открытым исследованиям).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/gaming.yml` (Gaming settings), строка 92. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
