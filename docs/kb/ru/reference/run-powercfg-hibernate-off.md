---
id: "run-powercfg-hibernate-off"
title: "powercfg.exe /hibernate off"
section: "reference"
area: "power"
order: 10
summary: "Гибернация и быстрый запуск выключены: файл гибернации (гигабайты) удаляется, каждое включение становится полной чистой загрузкой."
sources: ["playbook/Configuration/Tasks/services.yml:30", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Программа Windows `powercfg.exe` с аргументами `/hibernate off`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | `hibernate-off` | все | [services.yml:30](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services.yml#L30) |

## Зачем

Гибернация и быстрый запуск выключены: файл гибернации (гигабайты) удаляется, каждое включение становится полной чистой загрузкой. Коды выхода powercfg не документированы, поэтому результат читает проверка в конце (HibernateEnabled = 0) и останавливает установку, если не сработало.

Раздел файла: Выбор пользователя (выключено по умолчанию): каждая опция отнимает реальную функцию.

## Опция

Опция `hibernate-off` «Switch off hibernation and Fast Startup» (Выключить гибернацию) в AME Wizard (выключена по умолчанию). Выключает гибернацию и быстрый запуск: каждое включение ПК становится полной загрузкой, место hiberfil.sys освобождается.

## Как проверяется

Проверка читает `HibernateEnabled` в `HKLM\SYSTEM\CurrentControlSet\Control\Power`: 0 или нет значения = PASS; иначе сразу после установки FAIL, позже INFO.

## Как вернуть

Undo Domain OS возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше). Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/services.yml` (Services and background work), строка 30. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
