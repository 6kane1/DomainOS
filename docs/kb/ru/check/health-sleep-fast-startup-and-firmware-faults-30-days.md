---
id: "health-sleep-fast-startup-and-firmware-faults-30-days"
title: "Сбои сна, быстрого запуска или прошивки"
section: "check"
area: "windows-health"
order: 950
summary: "В журнале System за последние 30 дней есть неудачное пробуждение из гибернации (Kernel-Boot 16), неудачный быстрый запуск (Kernel-Boot 29 или Kernel-Power 41 во время него), сброс аппаратным сторожем (Kernel-Power 142..."
sources: ["playbook/Executables/Check-DomainOS.ps1:1196"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN  
**Строка отчёта:** `Sleep, Fast Startup and firmware faults (30 days)`

## Что это значит

В журнале System за последние 30 дней есть неудачное пробуждение из гибернации (Kernel-Boot 16), неудачный быстрый запуск (Kernel-Boot 29 или Kernel-Power 41 во время него), сброс аппаратным сторожем (Kernel-Power 142), BIOS, изменивший настройки памяти во время сна (137; само по себе только INFO), или отключённая гибернация из-за устаревшего файла запуска (601).

## Что делать

Обновите BIOS, затем драйверы чипсета и накопителя; для 601 установите обновления Windows. Если быстрый запуск продолжает сбоить, выключите его: Панель управления > Электропитание > Действия кнопок питания.

## Ожидается

`none`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1196. Страница создана скриптом `tools/gen-kb.py`.
