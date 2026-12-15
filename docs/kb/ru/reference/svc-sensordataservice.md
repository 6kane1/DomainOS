---
id: "svc-sensordataservice"
title: "Служба SensorDataService"
section: "reference"
area: "services"
order: 170
summary: "Без датчиков, отпечатка, смарт-карт и геолокации (svc-no-sensors)."
sources: ["playbook/Configuration/Tasks/services.yml:70", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Служба Windows `SensorDataService` (ключ `HKLM\SYSTEM\CurrentControlSet\Services\SensorDataService`, значение `Start`).

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| тип запуска 4 (отключена) | `svc-no-sensors` | все | [services.yml:70](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services.yml#L70) |

## Зачем

Без датчиков, отпечатка, смарт-карт и геолокации (svc-no-sensors). Все эти службы запускаются только по требованию и простаивают на настольном ПК без такого оборудования. Перестают работать: сканеры отпечатков и вход Windows Hello по отпечатку (WbioSrvc, служба биометрии; входу по лицу она тоже нужна), смарт-карты и их считыватели (SCardSvr, ScDeviceEnum), геолокация: автоматический часовой пояс по местоположению, «Карты», «Поиск устройства» (lfsvc, MapsBroker), автоповорот и автояркость ноутбука (SensorService, SensrSvc, SensorDataService), платежи в «Кошельке» (WalletService) и пользовательская служба записи (BcastDVRUserService; Game DVR и запись Game Bar уже выключены).

Раздел файла: Оборудование, которого нет на этом ПК (с 2.5.7; каждое пунктом опции, выключено по умолчанию).

## Опция

Опция `svc-no-sensors` «No sensors, fingerprint, smart cards, location (and auto time zone)» (Без датчиков, отпечатка, смарт-карт) в AME Wizard (выключена по умолчанию). Выключает службы датчиков, биометрии, смарт-карт, геолокации, карт и кошелька. Не работают вход по отпечатку, смарт-карты, автоматический часовой пояс, автоповорот и автояркость ноутбука.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает тип запуска (и работает ли служба, если плейбук её останавливает). Расхождение = FAIL; сразу после установки оно останавливает установку. Если службы или задачи нет в этой сборке Windows, результат SKIP.

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением. Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/services.yml` (Services and background work), строка 70. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
