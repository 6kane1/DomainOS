---
id: cpu-topology
title: Топология процессора
section: toolbox
area: cores
order: 10
summary: Показывает ядра, потоки и процессор этого ПК; ничего не меняет.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/ffi/pages/mod.rs]
---
## Что делает

Показывает название процессора и число физических ядер и логических потоков так, как Toolbox читает их из Windows. Сетки ядер в [Маске игры](kb:toolbox/game-mask), [Аффинити процесса](kb:toolbox/process-affinity) и [Программах](kb:toolbox/programs) используют ту же топологию.

## Что записывает

Ничего.

## Как вернуть

Возвращать нечего.

## Когда не нужен

Когда вы и так знаете устройство своего процессора. Это справка для инструментов ядер.
