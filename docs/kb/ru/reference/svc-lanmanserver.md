---
id: "svc-lanmanserver"
title: "Служба LanmanServer"
section: "reference"
area: "services"
order: 130
summary: "Без общего доступа к этому ПК (svc-no-sharing): служба «Сервер»."
sources: ["playbook/Configuration/Tasks/services.yml:58", "playbook/Configuration/Tasks/services.yml:59", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Служба Windows `LanmanServer` (ключ `HKLM\SYSTEM\CurrentControlSet\Services\LanmanServer`, значение `Start`).

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| тип запуска 4 (отключена) | `svc-no-sharing` | все | [services.yml:58](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services.yml#L58) |
| остановить | `svc-no-sharing` | все | [services.yml:59](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services.yml#L59) |

## Зачем

Без общего доступа к этому ПК (svc-no-sharing): служба «Сервер». Перестают работать: папки и принтеры, которые этот ПК открывает другим компьютерам (входящий SMB, порт 445 закрывается), некоторые программы резервного копирования и удалённого управления. Открытие общих папок других компьютеров (LanmanWorkstation) не затрагивается и работает.

Раздел файла: Оборудование, которого нет на этом ПК (с 2.5.7; каждое пунктом опции, выключено по умолчанию).

## Опция

Опция `svc-no-sharing` «No file sharing from this PC (other PCs' shares still open)» (Без общего доступа к этому ПК) в AME Wizard (выключена по умолчанию). Выключает службу «Сервер» (LanmanServer): другие компьютеры не откроют общие папки и принтеры этого ПК, порт 445 закрыт. Открывать чужие общие папки можно.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает тип запуска (и работает ли служба, если плейбук её останавливает). Расхождение = FAIL; сразу после установки оно останавливает установку. Если службы или задачи нет в этой сборке Windows, результат SKIP. Служба, которая уже отключена, но ещё работает (её запустил триггер во время установки), = WARN: она остановится после перезагрузки.

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением. Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/services.yml` (Services and background work), строка 58. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
