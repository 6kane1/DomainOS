---
id: "run-set-capabilities-group-faxscan"
title: "Скрипт Set-Capabilities.ps1 -Group FaxScan"
section: "reference"
area: "services"
order: 260
summary: "Без факса и сканирования (cap-no-fax): сначала отключается служба «Факс», затем тем же способом, что и компонент лица, удаляется компонент «Факсы и сканирование Windows» (Print.Fax.Scan, в нём же и служба «Факс»)."
sources: ["playbook/Configuration/Tasks/services.yml:97", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Скрипт Domain OS `Set-Capabilities.ps1` (`playbook/Executables/Set-Capabilities.ps1`), аргументы: `-Group FaxScan`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | `cap-no-fax` | все | [services.yml:97](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services.yml#L97) |

## Зачем

Без факса и сканирования (cap-no-fax): сначала отключается служба «Факс», затем тем же способом, что и компонент лица, удаляется компонент «Факсы и сканирование Windows» (Print.Fax.Scan, в нём же и служба «Факс»). Перестают работать: отправка факсов и приложение «Факсы и сканирование»; некоторые сканеры сканируют только через него.

Раздел файла: Оборудование, которого нет на этом ПК (с 2.5.7; каждое пунктом опции, выключено по умолчанию).

## Опция

Опция `cap-no-fax` «No fax and scan: remove Fax and Scan (some scanners need it)» (Без факса и сканирования) в AME Wizard (выключена по умолчанию). Удаляет «Факсы и сканирование Windows» и выключает службу «Факс». Некоторые сканеры сканируют только через этот компонент.

## Как проверяется

Проверка смотрит компоненты Windows этой группы: ещё установлен = WARN (удаление может закончиться только после перезагрузки), удалён = PASS.

## Как вернуть

Undo Domain OS возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше). Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/services.yml` (Services and background work), строка 97. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
