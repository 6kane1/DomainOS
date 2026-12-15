---
id: "reg-createdesktopshortcutdefault"
title: "CreateDesktopShortcutDefault (EdgeUpdate)"
section: "reference"
area: "privacy"
order: 270
summary: "Edge остаётся, его лишние функции убираются (с 2.5.7, документированные политики Edge): без окна первого запуска, без помощника покупок, без рекомендаций и всплывающих подсказок о функциях, без боковой панели (с Copil..."
sources: ["playbook/Configuration/Tasks/privacy.yml:52", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `CreateDesktopShortcutDefault` в ключе `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:52](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L52) |

## Зачем

Edge остаётся, его лишние функции убираются (с 2.5.7, документированные политики Edge): без окна первого запуска, без помощника покупок, без рекомендаций и всплывающих подсказок о функциях, без боковой панели (с Copilot). Программа обновления Edge больше не возвращает ярлык на рабочий стол после обновления.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 52. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
