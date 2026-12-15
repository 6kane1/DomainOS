---
id: "run-rundll32-fthsvc-dll-fthsysprepspecialize"
title: "rundll32.exe fthsvc.dll,FthSysprepSpecialize"
section: "reference"
area: "gaming"
order: 230
summary: "Отказоустойчивая куча (Fault Tolerant Heap) выключена: после повторных сбоев Windows молча даёт программе более медленную «безопасную» кучу (документация Microsoft)."
sources: ["playbook/Configuration/Tasks/gaming.yml:93", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Программа Windows `%SystemRoot%\System32\rundll32.exe` с аргументами `fthsvc.dll,FthSysprepSpecialize`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | всегда | все | [gaming.yml:93](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/gaming.yml#L93) |

## Зачем

Отказоустойчивая куча (Fault Tolerant Heap) выключена: после повторных сбоев Windows молча даёт программе более медленную «безопасную» кучу (документация Microsoft). Уже выданные исправления кучи сбрасываются следующим шагом. Это не функция безопасности.

Раздел файла: Меньше фоновых прерываний (с 2.4.6; по документации Microsoft и открытым исследованиям).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Сам запуск скрипта не проверяется: скрипт завершает установку с ошибкой, если не смог сделать свою работу (код выхода не 0), причина пишется в `%ProgramData%\Domain OS\Logs\install.log`. Проверка показывает строки FAILED последней установки.

## Как вернуть

Undo Domain OS возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше).

## Источник

Файл задач `playbook/Configuration/Tasks/gaming.yml` (Gaming settings), строка 93. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
