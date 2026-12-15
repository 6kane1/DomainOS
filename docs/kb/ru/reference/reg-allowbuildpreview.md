---
id: "reg-allowbuildpreview"
title: "AllowBuildPreview (PreviewBuilds)"
section: "reference"
area: "updates"
order: 60
summary: "Без предварительных сборок Insider и без экспериментов с функциями (политики, с 2.2.6)."
sources: ["playbook/Configuration/Tasks/updates.yml:19", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `AllowBuildPreview` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\PreviewBuilds`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [updates.yml:19](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/updates.yml#L19) |

## Зачем

Без предварительных сборок Insider и без экспериментов с функциями (политики, с 2.2.6).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/updates.yml` (Windows Update), строка 19. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
