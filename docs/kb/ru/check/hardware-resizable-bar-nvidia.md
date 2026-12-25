---
id: "hardware-resizable-bar-nvidia"
title: "Resizable BAR выключен (NVIDIA)"
section: "check"
area: "hardware-and-stability"
order: 1100
summary: "nvidia-smi -q -d MEMORY показывает размер BAR1 намного меньше объёма видеопамяти (с включённым Resizable BAR BAR1 покрывает всю видеопамять, без него 256 МБ)."
sources: ["playbook/Executables/Check-DomainOS.ps1:1308"]
generated: true
---

**Область проверки:** Железо и стабильность  
**Статус:** WARN  
**Строка отчёта:** `Resizable BAR (NVIDIA)`

## Что это значит

nvidia-smi -q -d MEMORY показывает размер BAR1 намного меньше объёма видеопамяти (с включённым Resizable BAR BAR1 покрывает всю видеопамять, без него 256 МБ). Процессор тогда обращается к видеопамяти только через маленькое окно.

## Что делать

Включите в BIOS Above 4G Decoding и Re-Size BAR Support (CSM должен быть выключен). Драйвер тогда использует его в тех играх, для которых он знает выигрыш.

## Ожидается

`on`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1308. Страница создана скриптом `tools/gen-kb.py`.
