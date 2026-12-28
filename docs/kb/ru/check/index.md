---
id: "index"
title: "Результаты проверки"
section: "check"
order: 0
summary: "Что значит каждый WARN и FAIL проверки Domain OS и что с ним делать."
sources: ["playbook/Executables/Check-DomainOS.ps1"]
generated: true
---

Проверка (раздел «Проверка» в Domain OS Setup) только читает и ничего не меняет. Статусы: PASS как ожидалось, INFO для сведения, SKIP нет на этом ПК или не выбрано, WARN стоит посмотреть (не сбой Domain OS), FAIL отличается от того, что задал Domain OS, или сломано. Здесь одна страница на каждый вид WARN и FAIL.

| Область | Результат | Статус |
|---|---|---|
| Domain OS | [Список ожидаемых изменений не читается](kb:check/dos-the-list-of-expected-changes-expected-json-canno) | FAIL |
| Изменения плейбука | [Значение реестра отличается](kb:check/changes-path-name) | WARN/FAIL |
| Изменения плейбука | [Ключ реестра отличается](kb:check/changes-path-key) | WARN/FAIL |
| Изменения плейбука | [Служба всё ещё зарегистрирована](kb:check/changes-service-name) | FAIL |
| Изменения плейбука | [Тип запуска службы отличается](kb:check/changes-service-name-start-type) | WARN/FAIL |
| Изменения плейбука | [Состояние службы отличается](kb:check/changes-service-name-running) | WARN/FAIL |
| Изменения плейбука | [Состояние задачи планировщика отличается](kb:check/changes-task-path) | FAIL |
| Изменения плейбука | [Список установленных приложений не читается](kb:check/changes-installed-apps) | WARN |
| Изменения плейбука | [Список приложений для новых учётных записей не читается](kb:check/changes-apps-for-new-accounts) | WARN |
| Изменения плейбука | [Удалённое приложение вернулось](kb:check/changes-app-pat) | WARN/FAIL |
| Результаты скриптов | [Активная схема питания не Domain OS](kb:check/scripts-active-power-plan) | WARN/FAIL |
| Результаты скриптов | [Гибернация не выключена](kb:check/scripts-hibernation-hibernateenabled) | FAIL |
| Результаты скриптов | [Компонент Windows не удалён](kb:check/scripts-windows-component-g-g) | WARN |
| Результаты скриптов | [Задача автозапуска Toolbox отсутствует или неверна](kb:check/scripts-toolbox-autostart-task-domainscheduler) | FAIL |
| Результаты скриптов | [Файл программы Toolbox отсутствует](kb:check/scripts-toolbox-program) | FAIL |
| Изменения плейбука | [Опции не записаны: часть пунктов не проверить](kb:check/changes-undecided-item-s-depend-on-options-and-the-chose) | WARN |
| Папка данных Domain OS | [Папки данных Domain OS нет](kb:check/folder-apply-the-playbook-it-creates) | FAIL |
| Папка данных Domain OS | [Папка данных является ссылкой или файлом](kb:check/folder-remove-it-and-install-domain) | FAIL |
| Папка данных Domain OS | [У папки данных недоверенный владелец](kb:check/folder-d-owner) | FAIL |
| Папка данных Domain OS | [Папка данных наследует права](kb:check/folder-d-inheritance) | FAIL |
| Папка данных Domain OS | [У папки данных нет нужного права](kb:check/folder-need-need) | FAIL |
| Папка данных Domain OS | [Другие учётные записи могут писать в папку данных](kb:check/folder-d-write-rights) | FAIL |
| Папка данных Domain OS | [Ссылка внутри папки данных](kb:check/folder-link-inside-the-data-folder-fullname) | FAIL |
| Папка данных Domain OS | [Другие учётные записи могут писать в файл в папке данных](kb:check/folder-write-rights-on-fullname) | FAIL |
| Папка данных Domain OS | [Файл в папке данных принадлежит чужой учётной записи](kb:check/folder-fullname-belongs-to-o) | WARN |
| Папка данных Domain OS | [Права файла в папке данных не читаются](kb:check/folder-fullname) | WARN |
| Откат Domain OS | [Сохранённое состояние для отката отсутствует или непригодно](kb:check/undo-saved-state-f) | FAIL |
| Откат Domain OS | [Копия Domain OS Setup в Program Files](kb:check/undo-domain-os-setup) | FAIL |
| Откат Domain OS | [Список разрешённого для отката неполный](kb:check/undo-undo-s-allow-list-does-not-cover-everything-the) | FAIL |
| Откат Domain OS | [В списке отката есть собственная запись Domain OS](kb:check/undo-undo-s-allow-list-lists-domain-os-own-record) | FAIL |
| Откат Domain OS | [Пробный прогон отката не завершился](kb:check/undo-dry-run-of-undo-whatif) | WARN |
| Откат Domain OS | [Пробный прогон отката сообщает о проблеме](kb:check/undo-undo-dry-run) | WARN/FAIL |
| Задачи Domain OS | [Задачи Domain OS не читаются](kb:check/tasks-domain-os) | WARN |
| Задачи Domain OS | [Задача Domain OS зарегистрирована неправильно](kb:check/tasks-domain-os-taskname) | FAIL |
| Задачи Domain OS | [Задача обслуживания отсутствует или отключена](kb:check/tasks-domain-os-p) | WARN |
| Задачи Domain OS | [Weekly upkeep не запускалась 30 дней](kb:check/tasks-weekly-upkeep-last-run) | WARN |
| Задачи Domain OS | [Остатки Domain Net](kb:check/tasks-domain-net-left-over) | WARN |
| Задачи Domain OS | [Оставшаяся одноразовая задача](kb:check/tasks-left-over-task-n) | WARN |
| Задачи Domain OS | [Автозапуск Toolbox неверен или отсутствует](kb:check/tasks-toolbox-autostart-domainscheduler) | FAIL |
| Задачи Domain OS | [Toolbox не установлен](kb:check/tasks-domain-os-toolbox) | FAIL |
| Версия и журналы | [Установленная версия отличается от версии проверки](kb:check/install-version-applied-last-history-log) | WARN |
| Версия и журналы | [Последняя установка не завершилась](kb:check/install-the-last-install-did-not-finish) | WARN |
| Версия и журналы | [Откат не завершился](kb:check/install-undo-did-not-finish) | WARN |
| Версия и журналы | [Выбранные опции не записаны](kb:check/install-options-chosen-at-the-install) | WARN |
| Версия и журналы | [Строка FAILED в install.log](kb:check/install-install-log-last-install) | FAIL |
| Версия и журналы | [Прежняя настройка не возвращена](kb:check/install-install-log-an-earlier-setting-was-not-put-back) | WARN |
| Версия и журналы | [Установка библиотек не удалась](kb:check/install-runtimes-log-last-run) | WARN |
| Версия и журналы | [Событие ошибки программы Domain OS](kb:check/install-event-providername-id-at-timecreated) | WARN |
| Версия и журналы | [Журналы событий не читаются](kb:check/install-event-logs) | WARN |
| Полезно знать | [Windows удерживается на 26H2 близко к концу обновлений](kb:check/notes-windows-is-held-on-26h2) | WARN |
| Безопасность | [Состояние Microsoft Defender не читается](kb:check/security-microsoft-defender) | FAIL |
| Безопасность | [Защита Defender в реальном времени выключена](kb:check/security-microsoft-defender-real-time-protection) | FAIL |
| Безопасность | [Защита от подделки выключена](kb:check/security-tamper-protection) | WARN |
| Чужие твики | [Задан MMCSS NoLazyMode](kb:check/tweaks-mmcss-nolazymode) | WARN |
| Чужие твики | [Задан ForceForegroundBoostDecay](kb:check/tweaks-forceforegroundboostdecay) | WARN |
| Чужие твики | [Порог длинных DPC остался от Domain OS 2.5.4/2.5.5](kb:check/tweaks-left-from-domain-os-2-5-4-2-5-5) | WARN |
| Чужие твики | [Потоковые DPC выключены](kb:check/tweaks-threaddpcenable) | WARN |
| Чужие твики | [Тик таймера по процессорам выключен](kb:check/tweaks-enablepercpuclocktickscheduling) | WARN |
| Чужие твики | [В CacheAwareScheduling стоит бит 0x10](kb:check/tweaks-cacheawarescheduling) | WARN |
| Чужие твики | [Глобальные запросы разрешения таймера включены](kb:check/tweaks-globaltimerresolutionrequests) | WARN |
| Чужие твики | [Очередь ввода мыши или клавиатуры уменьшена](kb:check/tweaks-the-queue-only-fills-when) | WARN |
| Чужие твики | [Защита от Spectre / Meltdown выключена](kb:check/tweaks-processor-security-workarounds-featuresettingsov) | WARN |
| Чужие твики | [Список уязвимых драйверов выключен](kb:check/tweaks-windows-list-of-vulnerable-drivers-vulnerabledri) | WARN |
| Чужие твики | [Изменена настройка питания процессора (от сети)](kb:check/tweaks-p-plugged-in) | WARN |
| Чужие твики | [SysMain не работает](kb:check/tweaks-sysmain-service) | WARN |
| Чужие твики | [Сжатие памяти выключено](kb:check/tweaks-memory-compression) | WARN |
| Чужие твики | [Предзагрузка урезана](kb:check/tweaks-enableprefetcher) | WARN |
| Чужие твики | [Значение Superfetch неверно или выключено](kb:check/tweaks-enablesuperfetch) | WARN |
| Чужие твики | [Файл подкачки очищается при выключении](kb:check/tweaks-clearpagefileatshutdown) | WARN |
| Чужие твики | [Файла подкачки нет или он слишком мал](kb:check/tweaks-page-file) | WARN |
| Чужие твики | [Найден очиститель памяти](kb:check/tweaks-memory-cleaners) | WARN |
| Чужие твики | [Одновременно работают несколько сетевых ускорителей](kb:check/tweaks-network-boosters-running-at-the-same-time) | WARN |
| Чужие твики | [RSS ограничен одним ядром](kb:check/tweaks-maxnumrsscpus) | WARN |
| Чужие твики | [FastSendDatagramThreshold слишком мал](kb:check/tweaks-fastsenddatagramthreshold) | WARN |
| Чужие твики | [Receive-side scaling выключен](kb:check/tweaks-receive-side-scaling-global) | WARN |
| Чужие твики | [Твики таймера в bcdedit](kb:check/tweaks-boot-timer-tweaks-bcdedit) | WARN |
| Чужие твики | [TRIM для SSD выключен](kb:check/tweaks-ssd-trim-ntfs) | WARN |
| Состояние Windows | [Хранилище компонентов повреждено](kb:check/health-component-store-dism-checkhealth) | WARN/FAIL |
| Состояние Windows | [Проверка системных файлов нашла проблему](kb:check/health-system-files-sfc-verifyonly) | WARN/FAIL |
| Состояние Windows | [Устройство без драйвера](kb:check/health-device-without-a-driver-name) | WARN |
| Состояние Windows | [Устройство с ошибкой](kb:check/health-device-with-a-problem-name) | WARN |
| Состояние Windows | [Список устройств не читается](kb:check/health-devices) | WARN |
| Состояние Windows | [Ожидается перезагрузка](kb:check/health-restart-pending) | WARN |
| Состояние Windows | [Служба Центра обновления отключена или удалена](kb:check/health-windows-update-service) | FAIL |
| Состояние Windows | [Центр обновления не срабатывал 14 дней](kb:check/health-settings-windows-update) | WARN |
| Состояние Windows | [История Центра обновления не читается](kb:check/health-windows-update-history) | WARN |
| Состояние Windows | [Диски не читаются](kb:check/health-disks) | WARN |
| Состояние Windows | [Проблема со здоровьем диска](kb:check/health-disk-name) | WARN/FAIL |
| Состояние Windows | [Мало места на системном диске](kb:check/health-free-space-on-systemdrive) | WARN/FAIL |
| Состояние Windows | [Свободное место не читается](kb:check/health-free-space) | WARN |
| Состояние Windows | [Синие экраны за 7 дней](kb:check/health-blue-screens-7-days) | FAIL |
| Состояние Windows | [Неожиданные выключения за 7 дней](kb:check/health-unexpected-shutdowns-7-days) | WARN |
| Состояние Windows | [История выключений не читается](kb:check/health-shutdown-history) | WARN |
| Состояние Windows | [Windows ещё не запускалась полностью после применения Domain OS](kb:check/health-last-start-of-windows) | WARN |
| Состояние Windows | [Сбои сна, быстрого запуска или прошивки](kb:check/health-sleep-fast-startup-and-firmware-faults-30-days) | WARN |
| Состояние Windows | [История запусков не читается](kb:check/health-start-history) | WARN |
| Состояние Windows | [Журналы событий не читаются](kb:check/health-event-logs) | WARN |
| Железо и стабильность | [Зависания без синего экрана (живые дампы)](kb:check/hardware-hangs-without-a-blue-screen-live-dumps-7-days) | WARN |
| Железо и стабильность | [Живые дампы не читаются](kb:check/hardware-live-dumps) | WARN |
| Железо и стабильность | [Ошибки и сбросы дисков](kb:check/hardware-drive-errors-and-resets-7-days) | WARN |
| Железо и стабильность | [Ошибки дисков не читаются](kb:check/hardware-drive-errors) | WARN |
| Железо и стабильность | [Включены отладочные режимы](kb:check/hardware-debugging-modes-left-on) | WARN |
| Железо и стабильность | [Отладочные режимы не читаются](kb:check/hardware-debugging-modes) | WARN |
| Железо и стабильность | [USB- или Bluetooth-устройства постоянно отваливаются](kb:check/hardware-usb-and-bluetooth-dropouts-14-days) | WARN |
| Железо и стабильность | [Служба политики диагностики выключена](kb:check/hardware-diagnostic-policy-service-dps) | WARN |
| Железо и стабильность | [Фатальные аппаратные ошибки](kb:check/hardware-fatal-hardware-errors-kind) | FAIL |
| Железо и стабильность | [Аппаратные ошибки (исправленные)](kb:check/hardware-hardware-errors-kind) | WARN |
| Железо и стабильность | [Журнал аппаратных ошибок не читается](kb:check/hardware-hardware-errors-whea) | WARN |
| Железо и стабильность | [Ошибки и сбросы драйвера видеокарты](kb:check/hardware-graphics-driver-errors-and-resets-7-days) | WARN |
| Железо и стабильность | [События драйвера видеокарты не читаются](kb:check/hardware-graphics-driver-resets) | WARN |
| Железо и стабильность | [Видеокарта на меньшем числе линий PCIe (NVIDIA)](kb:check/hardware-pcie-lanes-f) | WARN |
| Железо и стабильность | [Видеокарта на меньшем числе линий PCIe](kb:check/hardware-pcie-link-name) | WARN |
| Железо и стабильность | [Линия PCIe не читается](kb:check/hardware-pcie-link-of-the-graphics-card) | WARN |
| Железо и стабильность | [Resizable BAR выключен (NVIDIA)](kb:check/hardware-resizable-bar-nvidia) | WARN |
| Железо и стабильность | [Память в одном канале](kb:check/hardware-memory-channels) | WARN |
| Железо и стабильность | [Память работает ниже номинала](kb:check/hardware-memory-speed) | WARN |
| Железо и стабильность | [Сведения о памяти не читаются](kb:check/hardware-memory) | WARN |
| Железо и стабильность | [Аппаратное планирование GPU поддерживается, но выключено](kb:check/hardware-hardware-accelerated-gpu-scheduling-name) | WARN |
| Железо и стабильность | [Монитор на встроенной графике](kb:check/hardware-monitor-connection) | WARN |
| Железо и стабильность | [Ноутбук в режиме энергосбережения](kb:check/hardware-laptop-power-mode) | WARN |
| Железо и стабильность | [Процессор замедлен прошивкой](kb:check/hardware-processor-slowdowns-by-firmware-7-days) | WARN |
| Domain OS | [Проверка запущена без прав администратора](kb:check/dos-administrator-rights) | FAIL |
| Domain OS | [expected.json от другой версии плейбука](kb:check/dos-expected-json-belongs-to-this-playbook) | FAIL |
| Domain OS | [Файл задач изменён после генерации expected.json](kb:check/dos-expected-json-matches-name) | FAIL |
| Domain OS | [Выбранные опции не записаны](kb:check/dos-chosen-options-recorded-hklm-software-domain-os) | FAIL |
| Domain OS | [Реестр вошедшего пользователя не найден](kb:check/dos-signed-in-user-registry) | WARN |
