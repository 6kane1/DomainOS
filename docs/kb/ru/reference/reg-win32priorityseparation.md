---
id: "reg-win32priorityseparation"
title: "Win32PrioritySeparation (PriorityControl)"
section: "reference"
area: "gaming"
order: 170
summary: "Кванты процессорного времени: Win32PrioritySeparation = 0x26 = 38 (с 2.4.16)."
sources: ["playbook/Configuration/Tasks/gaming.yml:50", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `Win32PrioritySeparation` в ключе `HKLM\SYSTEM\CurrentControlSet\Control\PriorityControl`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `38` (REG_DWORD) | всегда | все | [gaming.yml:50](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/gaming.yml#L50) |

## Зачем

Кванты процессорного времени: Win32PrioritySeparation = 0x26 = 38 (с 2.4.16). Кванты переменные и зависят от уровня QoS каждого потока (24H2 и новее, проверено в ядре 26300.10248): игра на переднем плане сохраняет квант 31 мс и постоянное повышение приоритета на +2, фоновые потоки получают кванты короче. Версии с 1.6.7 по 2.4.15 ставили 0x18 (фиксированные кванты 31 мс, без повышения для переднего плана); A/B-тест от 2026-11-19 (один ПК, CS2 на пустой карте) не нашёл измеримой разницы между ними. Откат возвращает прежнее значение.

Раздел файла: Запись и Game Bar выключены (с 1.6.8); игровой режим остаётся включённым.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/gaming.yml` (Gaming settings), строка 50. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
