<picture>
  <source media="(max-width: 640px)" srcset="docs/media/header-phone-ru.svg">
  <img src="docs/media/header-ru.svg" alt="Domain OS: Windows 11 Pro для игр" width="100%">
</picture>

[English](README.md) · **Русский** · [Сайт](https://domainos.dev/ru/) · [Все изменения](https://domainos.dev/ru/changes.html) · [Статьи](https://domainos.dev/ru/articles.html) · [Discord](https://discord.gg/wBGsV7WEpm)

Domain OS это плейбук для Windows 11 Pro. Он отключает фоновую работу, телеметрию и рекламу и задаёт короткий список игровых параметров и параметров питания. **Domain OS Setup** ставит его, проверяет, обновляет и откатывает.

### [Скачать Domain OS Setup](https://github.com/6kane1/DomainOS/releases/latest/download/DomainOS-Setup.exe)

Windows 11 Pro, 25H2 (26200) или 26H2 (26300). Для тех, кто понимает, что делают эти изменения.

## До и после

```diff
  HKLM\SYSTEM\CurrentControlSet\Control\PriorityControl
- Win32PrioritySeparation = 2
+ Win32PrioritySeparation = 38

  HKLM\SOFTWARE\Policies\Microsoft\Windows\GameDVR
- AllowGameDVR = (не задано)
+ AllowGameDVR = 0

  Служба DiagTrack
- тип запуска = автоматически
+ тип запуска = отключена

  План питания, от сети
- PCIe ASPM = умеренно
+ PCIe ASPM = выключено
```

38 это 0x26: число явно записывает то, что 2 и так значит в клиентской Windows, и заменяет значение от другого твика. Если параметр не меняли, разницы нет. Так описано [каждое изменение](https://domainos.dev/ru/changes.html): значение до и после, причина, проверка, откат.

## Что меняется

- **Игры.** Запись Game DVR выключена, аппаратное планирование GPU включено, ускорение указателя выключено, автоматическое обслуживание перенесено в еженедельное задание. Игровой режим остаётся включённым.
- **Питание.** Копия «Сбалансированного» без приостановки USB и PCIe ASPM. Настройки процессора не тронуты.
- **Службы и фон.** Отключены службы телеметрии, отчётов об ошибках и инвентаризации. Индексация файлов и гибернация вынесены в отдельные опции, по умолчанию выключенные.
- **Приватность.** Диагностические данные на самом низком уровне, который допускает Pro; нет рекламы в Пуске, Параметрах, Edge и на экране блокировки. ИИ-функции Windows и Edge выключены.
- **Обновления.** Без драйверов и предварительных сборок из Центра обновления, удержание на 26H2 по желанию. Обновления безопасности приходят.
- **Приложения.** Предустановленные приложения удаляются (опция). Copilot, Microsoft 365 Copilot, AI Hub и Quick Assist («Быстрая помощь») удаляются всегда.

Не тронуты: Defender, брандмауэр, SmartScreen, Secure Boot, TPM, целостность памяти. SysMain, MPO и сон ядер процессора остаются включёнными.

Средний FPS плейбук не поднимает. Разработчики античитов не подтверждали совместимость с Domain OS; проверьте правила своей платформы. [Что рассмотрено и не вошло](docs/REFERENCE.ru.md#рассмотрено-и-не-включено).

## Установка

1. Поставьте чистую Windows 11 Pro. До первого подключения к интернету запустите [`No-WU-Drivers.reg`](extras/No-WU-Drivers.reg), затем завершите обновления Windows и перезагрузитесь.
2. Запустите [`DomainOS-Setup.exe`](https://github.com/6kane1/DomainOS/releases/latest/download/DomainOS-Setup.exe). Defender остаётся включённым. Setup проверит ПК, покажет опции и значения за каждой из них, затем выполнит установку.
3. Перезагрузитесь (не «Завершение работы»: при быстром запуске оно сохраняет старые драйверы). Setup один раз откроется сам, закончит очистку приложений для учётной записи и выполнит быструю проверку.

Не ставьте поверх другие твики. По шагам: [domainos.dev/ru/install.html](https://domainos.dev/ru/install.html).

## Проверка

Последний шаг установки сравнивает ПК с [`expected.json`](playbook/Executables/expected.json), списком всех изменений, собранным из файлов задач. FAIL останавливает установку и называет файл задачи и строку. Раздел «Проверка» в Setup делает то же сравнение в любой момент. Он только читает и сохраняет на рабочий стол отчёт PASS / WARN / FAIL.

## Откат

До первого изменения Setup сохраняет состояние каждого параметра реестра, службы и задания, которые может затронуть. Откат записывает это состояние обратно, возвращает закреплённое в Пуске, панель задач и экран блокировки и удаляет всё, что добавила Domain OS. Windows переустанавливать не нужно. Удалённые приложения он перечисляет, вы ставите их из Store. [Что не возвращается](docs/REFERENCE.ru.md#откат).

```powershell
& "C:\Program Files\Domain OS\Setup\DomainOS-Setup.exe" --silent --undo
```

## Toolbox

<picture>
  <source media="(max-width: 640px)" srcset="toolbox/docs/media/toolbox-rules-phone-ru.png">
  <img src="toolbox/docs/media/toolbox-rules-ru.png" alt="Domain OS Toolbox: список инструментов и правила потоков профиля CS2" width="100%">
</picture>

Domain OS Toolbox ставится вместе с Domain OS и работает только на ней. Пока идёт игра, он выставляет приоритеты её собственных потоков по правилам профиля и возвращает их, когда игра закрывается. Без драйвера и внедрения в игру; фоновые программы не затронуты. [Исходники и подробности](toolbox/README.ru.md) · [Инструменты](https://domainos.dev/ru/scheduler.html)

## Подлинность файла

Exe собирает [GitHub Actions](.github/workflows/setup-release.yml), у файла есть аттестация сборки:

```
gh attestation verify DomainOS-Setup.exe -R 6kane1/DomainOS
```

До слияния [машина с Windows](.github/workflows/setup.yml) ставит, обновляет и откатывает Domain OS и сравнивает результат со снимком. Это Windows Server, а не игровой ПК: настоящие ПК отличаются, поэтому [сообщайте](https://github.com/6kane1/DomainOS/issues/new/choose), если что-то сломалось. Setup и Toolbox принимают только списки обновлений с подписью ECDSA P-256 и файлы, чья SHA-256 с ними совпала.

## Репозиторий

| Папка | Содержимое |
|---|---|
| [`playbook/`](playbook/Configuration/Tasks) | Файлы задач и скрипты: каждое значение с комментарием |
| [`setup/`](setup/README.md) | Domain OS Setup |
| [`toolbox/`](toolbox/README.ru.md) | Toolbox: ядро на Rust, окно на C++20 |
| [`tests/`](tests/README.md) | Набор тестов сборки и GitHub |
| [`tools/`](tools/README.md) | Генераторы, подпись, SBOM |
| [`docs/`](docs/kb/README.ru.md) | База знаний, [справочник](docs/REFERENCE.ru.md), [план](docs/ROADMAP.ru.md) |

[Архитектура](ARCHITECTURE.md) · [Модель угроз](THREATMODEL.md) · [Политика безопасности](SECURITY.md) · [История изменений](CHANGELOG.ru.md) · [Услуги](https://domainos.dev/ru/support.html)

## Команда и лицензия

**6kane1**, автор и разработчик. **Zero Unflesh (zero_wake)**, совладелец Domain OS и владелец AerialOS.

[Лицензия Domain OS](LICENSE), все права защищены. Код можно читать, официальные выпуски можно бесплатно использовать в личных некоммерческих целях на своих ПК. Для копирования, изменённых версий и продажи нужно письменное разрешение автора. Копии, опубликованные под MIT до 18 ноября 2026 года, остаются под MIT.

Windows является товарным знаком Microsoft; проект не содержит частей Windows.
