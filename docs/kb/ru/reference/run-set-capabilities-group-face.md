---
id: "run-set-capabilities-group-face"
title: "Скрипт Set-Capabilities.ps1 -Group Face"
section: "reference"
area: "services"
order: 240
summary: "Без входа по лицу (cap-no-face): компонент распознавания лица Windows Hello (компоненты Hello.Face.*) удаляется командой Remove-WindowsCapability."
sources: ["playbook/Configuration/Tasks/services.yml:84", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Скрипт Domain OS `Set-Capabilities.ps1` (`playbook/Executables/Set-Capabilities.ps1`), аргументы: `-Group Face`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | `cap-no-face` | все | [services.yml:84](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services.yml#L84) |

## Зачем

Без входа по лицу (cap-no-face): компонент распознавания лица Windows Hello (компоненты Hello.Face.*) удаляется командой Remove-WindowsCapability. Имеет смысл только на ПК без инфракрасной (Hello) камеры. Set-Capabilities.ps1 запоминает, какие компоненты удалил; откат ставит их снова (для этого нужен Центр обновления; иначе их возвращает Параметры > Система > Дополнительные компоненты > Добавить). Отсутствующий компонент означает, что делать нечего; ошибка пишется в журнал и никогда не останавливает установку. Пока компонент на месте, проверка предупреждает.

Раздел файла: Оборудование, которого нет на этом ПК (с 2.5.7; каждое пунктом опции, выключено по умолчанию).

## Опция

Опция `cap-no-face` «No face sign-in: remove Hello face (PCs without an IR camera)» (Без входа по лицу) в AME Wizard (выключена по умолчанию). Удаляет компонент распознавания лица Windows Hello. Имеет смысл только на ПК без инфракрасной камеры. Откат ставит его снова через Центр обновления.

## Как проверяется

Проверка смотрит компоненты Windows этой группы: ещё установлен = WARN (удаление может закончиться только после перезагрузки), удалён = PASS.

## Как вернуть

Undo Domain OS возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше). Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/services.yml` (Services and background work), строка 84. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
