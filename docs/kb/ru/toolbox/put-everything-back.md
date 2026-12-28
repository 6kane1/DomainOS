---
id: put-everything-back
title: Вернуть всё как было
section: toolbox
area: journal
order: 23
summary: Возвращает всё, что Toolbox изменил в запущенных программах, и выключает «Потоки игры».
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/ffi/pages/mod.rs, toolbox/core/src/auto/controller.rs, toolbox/core/src/system/maintenance.rs, toolbox/README.md]
---
## Что делает

Одна кнопка (та же есть на стартовой странице и в панели трея), которая:

- возвращает все значения, которые Toolbox изменил в запущенных программах: приоритеты потоков и процесса игры, маску и аффинити игры, ядра программ из списка [Программ](kb:toolbox/programs);
- выключает [Потоки игры](kb:toolbox/game-threads);
- возвращает режим андервольта NVIDIA к стандарту;
- выключает разрешения для игр Easy Anti-Cheat и VALORANT.

## Что записывает

- `HKCU\Software\DomainScheduler`: `EacGames` и `VanguardGames` = false; `GameThreadsOn` удаляется, так что и следующий запуск Toolbox ничего не меняет.
- `%ProgramData%\Domain OS Toolbox\session.json` помечается чистым, когда все значения вернулись. Значение, которое не удалось вернуть, остаётся сохранённым и восстанавливается при следующем запуске.
- Видеокарта: фиксация частоты и смещения андервольта возвращаются к стандарту.

## Как вернуть

Снова включите «Потоки игры» и, если нужно, заново дайте оба разрешения для античитов в [Профиле игры](kb:toolbox/game-profile).

Настройки Windows, записанные другими инструментами, этой кнопкой не возвращаются: у [Изменений системы](kb:toolbox/system-changes), [Резерва ядер](kb:toolbox/core-reserve), [Прерываний](kb:toolbox/interrupts), [Драйвера NVIDIA](kb:toolbox/nvidia-driver) и удалённых записей [Автозапуска](kb:toolbox/autostart) свой способ отката, а **«Сброс к заводским»** в «Параметрах» возвращает их все вместе.

## Когда не нужен

Когда «Потоки игры» выключены и игра не запущена: тогда в запущенных программах ничего не изменено.
