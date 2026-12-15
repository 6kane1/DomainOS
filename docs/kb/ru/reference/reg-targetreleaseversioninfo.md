---
id: "reg-targetreleaseversioninfo"
title: "TargetReleaseVersionInfo (WindowsUpdate)"
section: "reference"
area: "updates"
order: 30
summary: "Остаться на одной версии: Центр обновления предлагает только обновления для неё."
sources: ["playbook/Configuration/Tasks/updates.yml:11", "playbook/Configuration/Tasks/updates.yml:12", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `TargetReleaseVersionInfo` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `26H2` (REG_SZ) | `updates-no-feature` | 26200 | [updates.yml:11](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/updates.yml#L11) |
| `26H2` (REG_SZ) | `updates-no-feature` | 26300 | [updates.yml:12](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/updates.yml#L12) |

## Зачем

Остаться на одной версии: Центр обновления предлагает только обновления для неё. Строка задана для каждой поддерживаемой сборки, применяется та, что совпадает с ПК (26200 = 25H2, 26300 = 26H2). Обе удерживаются на 26H2: 25H2 теряет обновления безопасности в октябре 2027, 26H2 в октябре 2028, а переход 25H2 на 26H2 это небольшое обновление-активатор с одной перезагрузкой. Microsoft документирует эти политики для Pro и выше.

## Опция

Опция `updates-no-feature` «Hold Windows on 26H2 (no further feature updates)» (Остаться на Windows 26H2) в AME Wizard (включена по умолчанию). Windows остаётся на 26H2 (с 25H2 один раз обновится до неё) и не переходит на следующую сама. Обновления безопасности и накопительные обновления приходят как обычно, у 26H2 до октября 2028.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением. Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/updates.yml` (Windows Update), строка 11. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
