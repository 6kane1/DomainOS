---
id: "reg-preventhandwritingdatasharing"
title: "PreventHandwritingDataSharing (TabletPC)"
section: "reference"
area: "privacy"
order: 160
summary: "Ввод, рукописный ввод и речь: Windows не учится на том, что вы печатаете и пишете, онлайн-распознавание речи выключено, образцы почерка и отчёты об ошибках не отправляются."
sources: ["playbook/Configuration/Tasks/privacy.yml:37", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `PreventHandwritingDataSharing` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\TabletPC`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [privacy.yml:37](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L37) |

## Зачем

Ввод, рукописный ввод и речь: Windows не учится на том, что вы печатаете и пишете, онлайн-распознавание речи выключено, образцы почерка и отчёты об ошибках не отправляются.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 37. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
