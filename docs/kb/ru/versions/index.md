---
id: "index"
title: "Версии"
section: "versions"
order: 0
summary: "История изменений плейбука, Setup и Toolbox по версиям."
sources: ["CHANGELOG.ru.md"]
generated: true
---

Здесь то, что делали прошлые версии и когда это изменилось. Текущее поведение описано в справочнике изменений.

| Версия | Часть | Кратко |
|---|---|---|
| [28.12.2026](kb:versions/setup-2-1-1) | Domain OS Setup | «Установить снова». |
| [28.12.2026](kb:versions/setup-2-1-0) | Domain OS Setup | Новый вид, как у domainos.dev. |
| [24.12.2026](kb:versions/setup-2-0-2) | Domain OS Setup | Первая публичная версия нового Setup. |
| [21.12.2026](kb:versions/setup-2-0-1) | Domain OS Setup | Новое окно. |
| [17.12.2026](kb:versions/setup-2-0-0) | Domain OS Setup | Domain OS приходит пакетами. |
| [28.12.2026](kb:versions/playbook-2-6-1) | Изменения Windows | SysMain запускается уже во время установки. |
| [28.12.2026](kb:versions/playbook-2-6-0) | Изменения Windows | ИИ и Copilot убраны, всегда: приложения Copilot, Microsoft 365 Copilot (Microsoft.MicrosoftOfficeHub) и AI Hub удаляются при любых опциях (раньше только с «Убрать предустановленные приложения»). |
| [15.12.2026](kb:versions/playbook-2-5-2) | Изменения Windows | Domain OS Setup — единственный способ установить, проверить, обновить и откатить Domain OS. |
| [2.5.1](kb:versions/playbook-2-5-1) | Плейбук | Quick Assist удаляется всегда, при любых опциях; откат перечисляет его для Store. |
| [2.4.17](kb:versions/playbook-2-4-17) | Плейбук | Keep after updates: задача (\Domain OS\Keep after updates, от SYSTEM, при каждом запуске) заново записывает 5 значений Cross Device Resume после того, как обновления Windows удаляют переключатель. |
| [2.4.16](kb:versions/playbook-2-4-16) | Плейбук | Win32PrioritySeparation = 0x26 (решение владельца от 09.12.2026). |
| [2.3.5](kb:versions/playbook-2-3-5) | Плейбук | Инструкция по драйверам больше не открывается сама после установки; открывалось только «Что нового». |
| [2.3.2](kb:versions/playbook-2-3-2) | Плейбук | Плейбук ставит нативный Toolbox (один exe около 8 МБ, ничего устанавливать не нужно; настройки и данные прежнего Toolbox сохраняются). |
| [2.3.0](kb:versions/playbook-2-3-0) | Плейбук | Microsoft Store остаётся даже с опцией «Maximum». |
| [2.2.4](kb:versions/playbook-2-2-4) | Плейбук | Domain-OS-<версия>.apbx собирается workflow .github/workflows/apbx-build.yml на машинах GitHub и аттестуется. |
| [2.1.9](kb:versions/playbook-2-1-9) | Плейбук | Права администратора без запроса UAC по умолчанию выключены. |
| [2.1.1](kb:versions/playbook-2-1-1) | Плейбук | Уведомления выключены по умолчанию не отмечено. |
| [2.1.0](kb:versions/playbook-2-1-0) | Плейбук | Windows 11 25H2 и 26H2. |
| [2.0](kb:versions/playbook-2-0) | Плейбук | С тех пор правило такое: Defender, SmartScreen, VBS / защита памяти, TPM и Secure Boot не трогаются — ни плейбуком, ни Toolbox. |
| [1.6.8](kb:versions/playbook-1-6-8) | Плейбук | Game Bar выключен (приложение остаётся) и Xbox mode выключен. |
| [1.6.2](kb:versions/playbook-1-6-2) | Плейбук | Версии 1.5.7-1.6.0 выключали запуск гипервизора, если виртуализация в BIOS была выключена (если потом включить виртуализацию, целостность памяти и VBS молча не запустились бы). |
| [1.6.0](kb:versions/playbook-1-6-0) | Плейбук | Версии 1.5.0-1.6.0 выключали больше служб (диагностику, синхронизацию, мелкие драйверы, печать, Bluetooth, базовые службы, политику перезагрузки); установка 1.6.0 или новее возвращает всё это к значениям, которые были... |
| [1.5.9](kb:versions/playbook-1-5-9) | Плейбук | До 1.5.8 включительно плейбук выключал службы диагностики, синхронизации и фоновые службы, мелкие системные драйверы; печать и Bluetooth можно было выключить необязательными галочками. |
| [2.2.0](kb:versions/toolbox-2-2-0) | Toolbox | Новый вид, как у domainos.dev: слева список инструментов, справа открытый инструмент, разделы стали вкладками в шапке. |
| [1.17.0](kb:versions/toolbox-1-17-0) | Toolbox | Toolbox — нативная программа: ядро на Rust и окно на C++20 с Dear ImGui и DirectX 11 в одном статическом exe. |
| [1.15.0](kb:versions/toolbox-1-15-0) | Toolbox | Toolbox собирается на машинах GitHub workflow-ом .github/workflows/toolbox-build.yml, и каждый exe получает подписанное подтверждение происхождения сборки. |
| [1.12.0](kb:versions/toolbox-1-12-0) | Toolbox | В Toolbox 1.6-1.11 были необязательные переключатели «тестового режима», менявшие защиту на скорость: выключение защиты памяти / VBS / гипервизора, обходов Spectre и Meltdown, стандартной защиты от эксплойтов, политик... |
