#!/usr/bin/env python3
"""Domain OS - builds the generated parts of the knowledge base (docs/kb).

Run from anywhere:  python3 tools/gen-kb.py            (writes the pages)
                    python3 tools/gen-kb.py --missing  (also prints the text blocks that have no entry in the
                                                        translation files yet, as JSON to fill in)

It rewrites ONLY these folders, for both languages (docs/kb/en, docs/kb/ru):
  reference/  one card per change of the playbook, grouped by area, with an index page per area.
              Source: playbook/Executables/expected.json (every change with its task file and line; built by
              tools/gen-expected.py), the task files playbook/Configuration/Tasks/*.yml (the comment block above an
              action is the WHY), playbook/playbook.conf (the option names and defaults) and setup/src/setup.cpp (the option
              titles and short descriptions Domain OS Setup shows, English and Russian).
  check/      one page per kind of WARN or FAIL result of playbook/Executables/Check-DomainOS.ps1 (its Add-Result
              calls: area, what, advice).
  versions/   one page per version of CHANGELOG.md / CHANGELOG.ru.md.

Texts written by hand (cleaned English and the Russian translation of every comment block, the meaning and fix of every
check result) live in docs/kb/_i18n/why.json and docs/kb/_i18n/check.json. A comment block that changes in a task file
no longer matches its entry: the English card then shows the comment as it is, the Russian card the English text with a
note, and --missing lists it. Nothing else is read or written; the output is deterministic (sorted, no time stamps).
"""
import hashlib
import json
import os
import re
import shutil
import sys

import yaml

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLAYBOOK = os.path.join(ROOT, 'playbook')
TASKS = os.path.join(PLAYBOOK, 'Configuration', 'Tasks')
EXPECTED = os.path.join(PLAYBOOK, 'Executables', 'expected.json')
CHECK_PS1 = os.path.join(PLAYBOOK, 'Executables', 'Check-DomainOS.ps1')
CONF = os.path.join(PLAYBOOK, 'playbook.conf')
SETUP_CPP = os.path.join(ROOT, 'setup', 'src', 'setup.cpp')
KB = os.path.join(ROOT, 'docs', 'kb')
I18N = os.path.join(KB, '_i18n')
REPO_URL = 'https://github.com/6kane1/DomainOS/blob/main/'
LANGS = ('en', 'ru')
GENERATED = ('reference', 'check', 'versions')

# ---------------------------------------------------------------------------------------------------------------- helpers


def slug(s, n=64):
    s = re.sub(r'[^a-z0-9]+', '-', s.lower()).strip('-')
    return s[:n].rstrip('-') or 'x'


def yq(s):
    """A YAML scalar for the front matter (always double-quoted JSON style, which YAML reads)."""
    return json.dumps(s, ensure_ascii=False)


def front(meta):
    out = ['---']
    for k in ('id', 'title', 'section', 'area', 'order', 'summary', 'sources', 'generated'):
        if k not in meta:
            continue
        v = meta[k]
        if isinstance(v, list):
            out.append(f'{k}: [' + ', '.join(yq(x) for x in v) + ']')
        elif isinstance(v, bool):
            out.append(f'{k}: {"true" if v else "false"}')
        elif isinstance(v, int):
            out.append(f'{k}: {v}')
        else:
            out.append(f'{k}: {yq(v)}')
    out.append('---')
    return '\n'.join(out) + '\n'


def md_escape_cell(s):
    return str(s).replace('|', '\\|').replace('\n', ' ')


def code(s):
    s = str(s)
    return '`' + s.replace('`', "'") + '`' if s != '' else '(empty)'


def first_sentence(text):
    text = text.strip()
    m = re.search(r'(.+?[.!?])(\s|$)', text)
    s = m.group(1) if m else text
    if len(s) > 220:
        s = s[:217].rstrip() + '...'
    return s


def write(path, text, written):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)
    written.append(path)


def load_json(path, default):
    if not os.path.exists(path):
        return default
    with open(path, encoding='utf-8') as f:
        return json.load(f)


# ------------------------------------------------------------------------------------------------------ translations


class Texts:
    """Hand-written cleaned English + Russian for each source text, looked up by the source text itself."""

    def __init__(self, path):
        self.path = path
        self.entries = {}
        for e in load_json(path, []):
            self.entries[e['src']] = e
        self.missing = {}
        self.used = set()

    def get(self, src, lang):
        if not src:
            return ''
        e = self.entries.get(src)
        if e:
            self.used.add(src)
            if lang == 'en':
                return e.get('en') or src
            if e.get('ru'):
                return e['ru']
        self.missing[src] = True
        if lang == 'en':
            return src
        return src + '\n\n*(Перевод этого текста ещё не готов: выше текст из исходника на английском.)*'


# ------------------------------------------------------------------------------------------------------- task files

MARK = re.compile(r'\[check:\s*\w+\]')


def clean_comment(lines):
    """Comment lines of a block -> one plain paragraph (markers and section dashes removed)."""
    out = []
    for l in lines:
        s = l.strip().lstrip('#').strip()
        s = MARK.sub('', s).strip()
        s = re.sub(r'^-{3,}\s*', '', s)
        s = re.sub(r'\s*-{3,}$', '', s)
        if s:
            out.append(s)
    text = ' '.join(out)
    text = re.sub(r'\s+', ' ', text).strip()
    return text


def parse_task_file(rel):
    """{line: {'why': text, 'group': text, 'note': text}} for every action line of a task file."""
    path = os.path.join(PLAYBOOK, 'Configuration', rel)
    with open(path, encoding='utf-8') as f:
        text = f.read()
    lines = text.splitlines()
    root = yaml.compose(text)
    action_lines = {}
    action_end = {}
    meta = {}
    for k, v in root.value:
        if k.value in ('title', 'description'):
            meta[k.value] = v.value
        if k.value != 'actions':
            continue
        for item in v.value:
            action_lines[item.start_mark.line + 1] = item
            action_end[item.start_mark.line + 1] = item.end_mark.line + 1
    info = {}
    cur = []          # comment lines being collected
    active = None     # the block in effect for the next actions
    prev_active = None
    group = ''
    inside_until = 0  # last line of a multi-line action
    inside_line = 0
    inside_indent = 0
    for no, raw in enumerate(lines, 1):
        s = raw.strip()
        if no <= inside_until and no not in action_lines:
            indent = len(raw) - len(raw.lstrip())
            if not s.startswith('#'):
                continue
            if indent > inside_indent:      # a comment inside the action's own mapping
                info[inside_line]['extra'].append(s)
                continue
        if not s:
            if cur:
                prev_active = active if active is not None else prev_active
            cur = []
            active = None
            continue
        if s.startswith('#'):
            body = s.lstrip('#').strip()
            if re.match(r'^-\s*!', body):          # an action that is commented out: its block is about it
                cur = ['__DROP__']
                continue
            if re.match(r'^-{3,}', body):           # a section header
                group = clean_comment([s])
                cur = []
                continue
            cur.append(s)
            continue
        if no in action_lines:
            if cur:
                if '__DROP__' in cur:
                    active = active if active is not None else prev_active
                else:
                    t = clean_comment(cur)
                    active = t if t and t.lower() not in ('(same as above)',) else (active or prev_active)
                cur = []
            note = ''
            m = re.search(r"\}\s*#\s*(.+)$", raw)
            if m:
                note = clean_comment(['# ' + m.group(1)])
            info[no] = {'why': active or '', 'group': group, 'note': note, 'extra': []}
            inside_line = no
            inside_indent = len(raw) - len(raw.lstrip())
            inside_until = action_end[no] if action_end[no] > no + 1 else 0
            continue
    for no, d in info.items():
        d['extra'] = clean_comment(d['extra'])
    return info, meta


# ------------------------------------------------------------------------------------------------------------ options


def load_options():
    with open(CONF, encoding='utf-8') as f:
        conf = f.read()
    opts = {}
    for m in re.finditer(r'<CheckboxOption(?P<attr>[^>]*)>\s*<Text>(?P<text>.*?)</Text>\s*<Name>(?P<name>.*?)</Name>', conf, re.S):
        opts[m.group('name')] = {'text': m.group('text').strip(), 'default': 'IsChecked="false"' not in m.group('attr')}
    with open(SETUP_CPP, encoding='utf-8') as f:
        cpp = f.read()
    for m in re.finditer(r'\{"(?P<name>[a-z0-9-]+)",\s*"(?P<tru>(?:[^"\\]|\\.)*)",\s*"(?P<ten>(?:[^"\\]|\\.)*)",\s*"(?P<dru>(?:[^"\\]|\\.)*)",\s*"(?P<den>(?:[^"\\]|\\.)*)",\s*"(?P<xru>(?:[^"\\]|\\.)*)",\s*"(?P<xen>(?:[^"\\]|\\.)*)"', cpp):
        n = m.group('name')
        if n in opts:
            un = lambda x: x.replace('\\"', '"')
            opts[n].update({'title_en': un(m.group('ten')), 'title_ru': un(m.group('tru')),
                            'det_en': un(m.group('xen')), 'det_ru': un(m.group('xru'))})
    return opts


# ---------------------------------------------------------------------------------------------------------- reference

AREAS = ['privacy', 'services', 'updates', 'gaming', 'interface', 'apps', 'power', 'tools']
AREA_TITLE = {
    'privacy': ('Privacy and advertising', 'Конфиденциальность и реклама'),
    'services': ('Services and background work', 'Службы и фоновая работа'),
    'updates': ('Windows Update', 'Центр обновления Windows'),
    'gaming': ('Gaming settings', 'Игровые настройки'),
    'interface': ('Interface', 'Интерфейс'),
    'apps': ('Preinstalled apps', 'Предустановленные приложения'),
    'power': ('Power', 'Питание'),
    'tools': ('Domain OS tools', 'Программы Domain OS'),
}
AREA_SUMMARY = {
    'privacy': ('Diagnostic data, advertising, suggestions, Edge extras and data-collection tasks.',
                'Диагностические данные, реклама, подсказки, лишнее в Edge и задачи сбора данных.'),
    'services': ('Services and scheduled jobs that are switched off, and the hardware options.',
                 'Службы и задачи планировщика, которые выключаются, и опции для отсутствующего оборудования.'),
    'updates': ('Feature-update hold, drivers from Windows Update, preview builds, Delivery Optimization.',
                'Удержание версии Windows, драйверы из Центра обновления, предварительные сборки, оптимизация доставки.'),
    'gaming': ('Captures, Game Bar, Game Mode, pointer, time slices, GPU scheduling, background interruptions.',
               'Запись, Game Bar, игровой режим, указатель, кванты времени, планирование GPU, фоновые прерывания.'),
    'interface': ('Explorer, taskbar, theme, notifications, UAC prompt, right-click menu, wallpapers.',
                  'Проводник, панель задач, тема, уведомления, окно UAC, контекстное меню, обои.'),
    'apps': ('Removed apps, the marks that keep them from coming back, OneDrive, Start pins.',
             'Удаляемые приложения, метки против их возврата, OneDrive, закрепления в Пуске.'),
    'power': ('The Domain OS power plan, hibernation and device power saving.',
              'План питания Domain OS, гибернация и экономия энергии устройств.'),
    'tools': ('Runtimes and the Domain OS app (Toolbox).', 'Библиотеки для игр и приложение Domain OS (Toolbox).'),
}


def area_of(it):
    f = it['file'].split('/')[-1]
    opt = (it.get('option') or '').lstrip('!')
    script = it.get('script') or ''
    if opt in ('power-plan', 'hibernate-off') or script == 'Set-DevicePower.ps1':
        return 'power'
    if f == 'apps.yml':
        return 'apps'
    if f == 'privacy.yml':
        return 'privacy'
    if f in ('services.yml', 'services-extended.yml'):
        return 'services'
    if f == 'updates.yml':
        return 'updates'
    if f == 'gaming.yml':
        return 'gaming'
    if f == 'interface.yml':
        return 'interface'
    if f == 'software.yml':
        if opt in ('apps-basic', 'apps-max'):
            return 'apps'
        if opt in ('wallpaper', 'taskbar-clean'):
            return 'interface'
        return 'tools'
    return 'tools'


def identity(it):
    k = it['kind']
    if k == 'registryValue':
        return (k, it['hive'], it['sub'].lower(), (it.get('value') or '').lower())
    if k == 'registryKey':
        return (k, it['path'].lower())
    if k == 'service':
        return (k, it['name'].lower())
    if k == 'scheduledTask':
        return (k, it['path'].lower())
    if k == 'appx':
        return (k, it['name'].lower())
    if k == 'run':
        return (k, (it.get('script') or it.get('exe') or '').lower(), (it.get('args') or '').lower())
    return (k, json.dumps(it, sort_keys=True))


def base_id(items):
    it = items[0]
    k = it['kind']
    if k == 'registryValue':
        v = it.get('value') or it['sub'].split('\\')[-1]
        return 'reg-' + slug(v, 48)
    if k == 'registryKey':
        last = it['path'].split('\\')[-1]
        if '\\deprovisioned\\' in it['path'].lower():
            return 'deprov-' + slug(last.split('_')[0], 48)
        return 'key-' + slug(last, 48)
    if k == 'service':
        return 'svc-' + slug(it['name'])
    if k == 'scheduledTask':
        return 'task-' + slug(it['path'].strip('\\').split('\\')[-1], 48)
    if k == 'appx':
        return 'app-' + slug(it['name'].rstrip('*'), 48)
    if k == 'run':
        s = it.get('script') or os.path.basename((it.get('exe') or '').replace('\\', '/'))
        return 'run-' + slug(os.path.splitext(s)[0] + ' ' + (it.get('args') or ''), 48)
    return 'item'


def long_id(items):
    it = items[0]
    k = it['kind']
    if k == 'registryValue':
        parts = it['sub'].split('\\')
        return 'reg-' + slug(parts[-1] + '-' + (it.get('value') or 'default'), 60)
    if k == 'scheduledTask':
        parts = it['path'].strip('\\').split('\\')
        return 'task-' + slug('-'.join(parts[-2:]), 60)
    return base_id(items) + '-' + hashlib.sha1(json.dumps(identity(it)).encode()).hexdigest()[:6]


def title_of(items, lang):
    it = items[0]
    k = it['kind']
    ru = lang == 'ru'
    if k == 'registryValue':
        v = it.get('value')
        last = it['sub'].split('\\')[-1]
        if not v:
            return (f'Значение по умолчанию ключа {last}' if ru else f'Default value of {last}')
        return f'{v} ({last})'
    if k == 'registryKey':
        last = it['path'].split('\\')[-1]
        if '\\deprovisioned\\' in it['path'].lower():
            name = last.split('_')[0]
            return (f'Метка «не ставить снова»: {name}' if ru else f'Do-not-provision mark: {name}')
        if it.get('operation') == 'add':
            return (f'Ключ {last} (создаётся)' if ru else f'Key {last} (created)')
        return (f'Ключ {last} (удаляется)' if ru else f'Key {last} (deleted)')
    if k == 'service':
        return (f'Служба {it["name"]}' if ru else f'Service {it["name"]}')
    if k == 'scheduledTask':
        name = it['path'].strip('\\').split('\\')[-1]
        return (f'Задача {name}' if ru else f'Task {name}')
    if k == 'appx':
        name = it['name'].rstrip('*')
        return (f'Приложение {name}' if ru else f'App {name}')
    if k == 'run':
        if it.get('script'):
            s = it['script'] + ((' ' + it['args']) if it.get('args') else '')
            return (f'Скрипт {s}' if ru else f'Script {s}')
        exe = os.path.basename(it.get('exe', '').replace('\\', '/'))
        return f'{exe} {it.get("args", "")}'.strip()
    return k


STARTUP = {0: ('boot', 'загрузка'), 1: ('system', 'система'), 2: ('automatic', 'автоматически'),
           3: ('manual', 'вручную'), 4: ('disabled', 'отключена')}


def value_row(it, lang):
    ru = lang == 'ru'
    k = it['kind']
    op = it.get('operation')
    if k == 'registryValue':
        if op == 'delete':
            return 'значение удаляется' if ru else 'value deleted'
        return f'{code(it.get("data", ""))} ({it.get("type", "")})'
    if k == 'registryKey':
        if op == 'add':
            return 'ключ создаётся' if ru else 'key created'
        return 'ключ удаляется' if ru else 'key deleted'
    if k == 'service':
        if op == 'change':
            st = int(it.get('startup', 4))
            name = STARTUP.get(st, (str(st), str(st)))[1 if ru else 0]
            return (f'тип запуска {st} ({name})' if ru else f'start type {st} ({name})')
        if op == 'stop':
            return 'остановить' if ru else 'stop'
        if op == 'start':
            return 'запустить' if ru else 'start'
        return op or ''
    if k == 'scheduledTask':
        return {'disable': ('отключить', 'disable'), 'enable': ('включить', 'enable'),
                'delete': ('удалить', 'delete')}.get(op, (op, op))[0 if ru else 1]
    if k == 'appx':
        return 'удалить для всех учётных записей и для новых' if ru else 'remove for every account and for new accounts'
    if k == 'run':
        return 'запускается при установке' if ru else 'runs during the install'
    return ''


def what_line(items, lang):
    it = items[0]
    k = it['kind']
    ru = lang == 'ru'
    if k == 'registryValue':
        v = it.get('value') or ('(по умолчанию)' if ru else '(Default)')
        return (f'Значение реестра {code(v)} в ключе {code(it["path"])}.' if ru
                else f'Registry value {code(v)} in {code(it["path"])}.')
    if k == 'registryKey':
        return (f'Ключ реестра {code(it["path"])}.' if ru else f'Registry key {code(it["path"])}.')
    if k == 'service':
        return (f'Служба Windows {code(it["name"])} (ключ `HKLM\\SYSTEM\\CurrentControlSet\\Services\\{it["name"]}`, значение `Start`).' if ru
                else f'Windows service {code(it["name"])} (key `HKLM\\SYSTEM\\CurrentControlSet\\Services\\{it["name"]}`, value `Start`).')
    if k == 'scheduledTask':
        return (f'Задача планировщика {code(it["path"])}.' if ru else f'Scheduled task {code(it["path"])}.')
    if k == 'appx':
        return (f'Пакет приложения (Appx) {code(it["name"])}: все пакеты семейства, у всех учётных записей и в образе для новых.' if ru
                else f'App package (Appx) {code(it["name"])}: every package of the family, for all accounts and in the image for new accounts.')
    if k == 'run':
        if it.get('script'):
            return (f'Скрипт Domain OS {code(it["script"])} (`playbook/Executables/{it["script"]}`), аргументы: {code(it.get("args") or "нет")}.' if ru
                    else f'Domain OS script {code(it["script"])} (`playbook/Executables/{it["script"]}`), arguments: {code(it.get("args") or "none")}.')
        return (f'Программа Windows {code(it.get("exe", ""))} с аргументами {code(it.get("args", ""))}.' if ru
                else f'Windows program {code(it.get("exe", ""))} with the arguments {code(it.get("args", ""))}.')
    return ''


def option_text(opt, opts, lang):
    ru = lang == 'ru'
    if not opt:
        return ('Всегда: не опция, применяется при любом выборе.' if ru else 'Always: not an option, applied whatever is chosen.')
    neg = opt.startswith('!')
    name = opt.lstrip('!')
    o = opts.get(name, {})
    # Domain OS Setup shows the titles of setup/src/setup.cpp in the language of Windows (the <Text> of playbook.conf
    # when setup.cpp has none).
    text = o.get('title_en') or o.get('text') or name
    det = o.get('det_ru' if ru else 'det_en') or ''
    dflt = o.get('default')
    if ru:
        d = 'включена по умолчанию' if dflt else 'выключена по умолчанию'
        lab = f'«{o.get("title_ru") or text}»'
        s = (f'Только когда опция `{name}` {lab} в Domain OS Setup НЕ отмечена ({d}).' if neg
             else f'Опция `{name}` {lab} в Domain OS Setup ({d}).')
    else:
        d = 'on by default' if dflt else 'off by default'
        s = (f'Only when the option `{name}` "{text}" is NOT ticked in Domain OS Setup ({d}).' if neg
             else f'Option `{name}` "{text}" in Domain OS Setup ({d}).')
    if det:
        s += ' ' + det
    return s


def check_text(items, lang):
    ru = lang == 'ru'
    it = items[0]
    k = it['kind']
    chk = it.get('check', 'fail')
    if any(i.get('check') == 'warn' for i in items):
        chk = 'warn'
    elif any(i.get('check') == 'user' for i in items):
        chk = 'user'
    if k == 'run':
        s = it.get('script') or os.path.basename(it.get('exe', '').replace('\\', '/'))
        special = {
            'Set-PowerPlan.ps1': ('Check reads the active power plan: "Domain OS" is PASS; another plan is FAIL right after the install and INFO later (your choice).',
                                  'Проверка читает активный план питания: «Domain OS» = PASS; другой план сразу после установки = FAIL, позже INFO (ваш выбор).'),
            'powercfg.exe': ('Check reads `HibernateEnabled` in `HKLM\\SYSTEM\\CurrentControlSet\\Control\\Power`: 0 or missing is PASS; otherwise FAIL right after the install and INFO later.',
                             'Проверка читает `HibernateEnabled` в `HKLM\\SYSTEM\\CurrentControlSet\\Control\\Power`: 0 или нет значения = PASS; иначе сразу после установки FAIL, позже INFO.'),
            'Set-Capabilities.ps1': ('Check lists the Windows components of the group: still installed is WARN (the removal may finish only after the restart), removed is PASS.',
                                     'Проверка смотрит компоненты Windows этой группы: ещё установлен = WARN (удаление может закончиться только после перезагрузки), удалён = PASS.'),
            'Install-DomainOS.ps1': ('Check looks for the autostart task `\\DomainScheduler` and the Toolbox program: missing or pointing elsewhere is FAIL.',
                                     'Проверка ищет задачу автозапуска `\\DomainScheduler` и программу Toolbox: нет или указывает не туда = FAIL.'),
            'Install-Runtimes.ps1': ('Check reads `runtimes.log`: every FAILED line of the last run is a WARN (a download can fail for reasons outside the PC).',
                                     'Проверка читает `runtimes.log`: каждая строка FAILED последнего запуска = WARN (загрузка может не пройти по причинам вне ПК).'),
            'Set-Upkeep.ps1': ('Check looks for the task `\\Domain OS\\Weekly upkeep`: missing, disabled or not run for 30 days is WARN.',
                               'Проверка ищет задачу `\\Domain OS\\Weekly upkeep`: нет, отключена или не запускалась 30 дней = WARN.'),
            'Set-KeepAfterUpdates.ps1': ('The five values this task writes are checked like any registry value (see the Cross Device Resume cards); the task itself is listed with the Domain OS tasks (normal rights, no window).',
                                         'Пять значений, которые пишет задача, проверяются как обычные значения реестра (см. карточки Cross Device Resume); сама задача проверяется вместе с задачами Domain OS (обычные права, без окна).'),
        }
        if s in special:
            return special[s][1 if ru else 0]
        return ('Сам запуск скрипта не проверяется: скрипт завершает установку с ошибкой, если не смог сделать свою работу (код выхода не 0), причина пишется в `%ProgramData%\\Domain OS\\Logs\\install.log`. Проверка показывает строки FAILED последней установки.' if ru
                else 'The run itself is not checked: the script stops the install when it cannot do its work (exit code other than 0) and writes the reason to `%ProgramData%\\Domain OS\\Logs\\install.log`. Check shows the FAILED lines of the last install.')
    what = {
        'registryValue': ('reads the value', 'читает значение'),
        'registryKey': ('looks whether the key is there', 'проверяет, есть ли ключ'),
        'service': ('reads the start type (and whether the service runs, when the playbook stops it)', 'читает тип запуска (и работает ли служба, если плейбук её останавливает)'),
        'scheduledTask': ('reads the state of the task', 'читает состояние задачи'),
        'appx': ('lists the installed and provisioned packages of the family', 'смотрит установленные и подготовленные для новых учётных записей пакеты семейства'),
    }[k][1 if ru else 0]
    if ru:
        s = f'Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) {what}. '
        if chk == 'warn':
            s += 'Расхождение = WARN, не FAIL: на некоторых сборках Windows не даёт записать это или переписывает его сама; установка не останавливается.'
        elif chk == 'user':
            s += 'Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».'
        else:
            s += 'Расхождение = FAIL; сразу после установки оно останавливает установку.'
        if k in ('service', 'scheduledTask'):
            s += ' Если службы или задачи нет в этой сборке Windows, результат SKIP.'
        if k == 'service' and any(i.get('operation') == 'stop' for i in items):
            s += ' Служба, которая уже отключена, но ещё работает (её запустил триггер во время установки), = WARN: она остановится после перезагрузки.'
        if k == 'appx':
            s += ' Позже: приложение, установленное снова (вами или обновлением Windows), = INFO; снова подготовленное для новых учётных записей = WARN.'
    else:
        s = f'The check (the Check section of Domain OS Setup and the last step of the install) {what}. '
        if chk == 'warn':
            s += 'A difference is WARN, not FAIL: some Windows builds refuse this write or rewrite it themselves; the install does not stop.'
        elif chk == 'user':
            s += 'Right after the install a difference is FAIL (the install stops). Later this is an ordinary setting you may change yourself: then it is INFO "changed since the install".'
        else:
            s += 'A difference is FAIL; right after the install it stops the install.'
        if k in ('service', 'scheduledTask'):
            s += ' A service or task this Windows build does not have is SKIP.'
        if k == 'service' and any(i.get('operation') == 'stop' for i in items):
            s += ' A service that is disabled but still running (a trigger started it during the install) is WARN: it stops after the restart.'
        if k == 'appx':
            s += ' Later: an app installed again (by you or a Windows update) is INFO; provisioned again for new accounts is WARN.'
    return s


def undo_text(items, opt, lang):
    ru = lang == 'ru'
    it = items[0]
    k = it['kind']
    path = (it.get('path') or '').lower()
    if k == 'appx':
        s = ('Откат (раздел «Откат» в Domain OS Setup) не ставит удалённые приложения сам: он показывает их список, а вы ставите нужные из Microsoft Store (сам Store возвращается автоматически).' if ru
             else 'Undo (the Undo section of Domain OS Setup) does not reinstall removed apps: it lists them and you install the ones you want from the Microsoft Store (the Store itself comes back automatically).')
    elif k == 'registryKey' and '\\deprovisioned\\' in path:
        s = ('Undo удаляет эту метку, после чего Store снова может поставить приложение.' if ru
             else 'Undo deletes this mark, so the Store can bring the app back.')
    elif k == 'registryKey' and 'uscheduler_oobe' in path:
        s = ('Не сохраняется и не возвращается Undo: Windows сама создаёт этот ключ снова со следующим обновлением компонентов.' if ru
             else 'Not saved and not put back by Undo: Windows writes this key again with the next feature update.')
    elif k == 'run':
        s = ('Откат возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше).' if ru
             else 'Undo puts back what the script did, from the saved state (details in "Why" above).')
    else:
        s = ('Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.' if ru
             else 'Undo (the Undo section of Domain OS Setup) puts back what was there before the first install: the state is saved before the first change.')
    if opt and not opt.startswith('!'):
        s += (' Только эту опцию: снимите её в Domain OS Setup (раздел «Установка») и нажмите «Применить»; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).' if ru
              else ' Only this option: untick it in Domain OS Setup (the Setup section) and press Apply; that update puts back what the option changed (removed apps excepted).')
    return s


def build_reference(manifest, opts, why, written):
    task_info = {}
    task_meta = {}
    for rel in manifest['taskFiles']:
        task_info[rel], task_meta[rel] = parse_task_file(rel)
    file_order = {rel: n for n, rel in enumerate(manifest['taskFiles'])}

    groups = {}
    order = []
    for it in manifest['items']:
        key = identity(it)
        if key not in groups:
            groups[key] = []
            order.append(key)
        groups[key].append(it)
    # ids: the short form, the long form where two cards would share it
    base = {}
    for key in order:
        base.setdefault(base_id(groups[key]), []).append(key)
    ids = {}
    for b, keys in base.items():
        if len(keys) == 1:
            ids[keys[0]] = b
        else:
            longs = {key: long_id(groups[key]) for key in keys}
            for key in keys:
                lid = longs[key]
                if list(longs.values()).count(lid) > 1:   # same key name and value in HKLM and HKCU
                    it0 = groups[key][0]
                    lid = lid.replace('reg-', 'reg-' + it0.get('hive', '').lower() + '-', 1) if lid.startswith('reg-') else \
                        lid + '-' + hashlib.sha1(json.dumps(key).encode()).hexdigest()[:6]
                ids[key] = lid
    if len(set(ids.values())) != len(ids):
        raise SystemExit('gen-kb: two reference cards got the same id')

    cards = []
    for key in order:
        items = groups[key]
        it = items[0]
        rel = it['file']
        inf = task_info.get(rel, {}).get(it['line'], {})
        card = {
            'id': ids[key], 'items': items, 'area': area_of(it),
            'sort': (file_order.get(rel, 99), it['line']),
            'why': inf.get('why', ''), 'group': inf.get('group', ''), 'note': inf.get('note', ''),
            'extra': inf.get('extra', ''), 'fdesc': task_meta.get(rel, {}).get('description', ''),
            'ftitle': task_meta.get(rel, {}).get('title', ''),
        }
        cards.append(card)

    for lang in LANGS:
        ru = lang == 'ru'
        by_area = {a: [] for a in AREAS}
        for c in sorted(cards, key=lambda c: c['sort']):
            by_area[c['area']].append(c)
        for area in AREAS:
            for n, c in enumerate(by_area[area], 1):
                items = c['items']
                it = items[0]
                why_src = c['why'] or c['group'] or c['fdesc']
                why_txt = why.get(why_src, lang)
                parts = [why_txt] if why_txt else []
                if c['note']:
                    parts.append(why.get(c['note'], lang))
                if c['extra']:
                    parts.append(why.get(c['extra'], lang))
                group_txt = why.get(c['group'], lang) if c['group'] and c['group'] != why_src else ''
                title = title_of(items, lang)
                summary_src = why.get(c['note'], lang) if c['note'] else why_txt
                summary = first_sentence(summary_src.split('\n\n*(')[0]) if summary_src else title
                srcs = sorted({f'playbook/Configuration/{i["file"]}:{i["line"]}' for i in items}) + ['playbook/Executables/expected.json']
                meta = {'id': c['id'], 'title': title, 'section': 'reference', 'area': area, 'order': n * 10,
                        'summary': summary, 'sources': srcs, 'generated': True}
                b = [front(meta)]
                b.append('## ' + ('Что меняется' if ru else 'What') + '\n\n' + what_line(items, lang) + '\n')
                b.append('## ' + ('Значение' if ru else 'Value') + '\n')
                hdr = ('| Значение | Опция | Сборки Windows | Где задано |' if ru else '| Set to | Option | Windows builds | Where |')
                rows = [hdr, '|---|---|---|---|']
                for i in items:
                    o = i.get('option') or ''
                    otxt = ('всегда' if ru else 'always') if not o else (f'не `{o[1:]}`' if ru and o.startswith('!') else f'not `{o[1:]}`' if o.startswith('!') else f'`{o}`')
                    bl = ', '.join(i.get('builds') or []) or ('все' if ru else 'all')
                    loc = f'{i["file"].split("/")[-1]}:{i["line"]}'
                    url = f'{REPO_URL}playbook/Configuration/{i["file"]}#L{i["line"]}'
                    rows.append(f'| {md_escape_cell(value_row(i, lang))} | {otxt} | {bl} | [{loc}]({url}) |')
                b.append('\n'.join(rows) + '\n')
                b.append('## ' + ('Зачем' if ru else 'Why') + '\n\n' + '\n\n'.join(p for p in parts if p) + '\n')
                if group_txt:
                    b.append(('Раздел файла: ' if ru else 'Part of the task file: ') + group_txt + '\n')
                opt_set = []
                for i in items:
                    o = i.get('option') or ''
                    if o not in opt_set:
                        opt_set.append(o)
                b.append('## ' + ('Опция' if ru else 'Option') + '\n\n' + '\n\n'.join(option_text(o, opts, lang) for o in opt_set) + '\n')
                b.append('## ' + ('Как проверяется' if ru else 'How Check verifies it') + '\n\n' + check_text(items, lang) + '\n')
                main_opt = next((o for o in opt_set if o and not o.startswith('!')), '')
                b.append('## ' + ('Как вернуть' if ru else 'How it is undone') + '\n\n' + undo_text(items, main_opt, lang) + '\n')
                fname = c['ftitle']
                b.append('## ' + ('Источник' if ru else 'Source') + '\n\n' +
                         (f'Файл задач `playbook/Configuration/{it["file"]}` ({fname}), строка {it["line"]}. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.' if ru
                          else f'Task file `playbook/Configuration/{it["file"]}` ({fname}), line {it["line"]}. This card is generated by `tools/gen-kb.py` from that file and `expected.json`.') + '\n')
                write(os.path.join(KB, lang, 'reference', c['id'] + '.md'), '\n'.join(b), written)
            # the area index
            t = AREA_TITLE[area][1 if ru else 0]
            meta = {'id': area, 'title': t, 'section': 'reference', 'area': area, 'order': AREAS.index(area) + 1,
                    'summary': AREA_SUMMARY[area][1 if ru else 0], 'sources': ['playbook/Configuration/Tasks/'], 'generated': True}
            b = [front(meta)]
            b.append(AREA_SUMMARY[area][1 if ru else 0] + '\n')
            b.append(('Всего карточек: ' if ru else 'Cards: ') + str(len(by_area[area])) + '\n')
            hdr = '| Изменение | Значение | Опция |' if ru else '| Change | Set to | Option |'
            rows = [hdr, '|---|---|---|']
            for c in by_area[area]:
                items = c['items']
                vals = '; '.join(dict.fromkeys(value_row(i, lang) for i in items))
                os_ = ', '.join(dict.fromkeys((i.get('option') or ('всегда' if ru else 'always')) for i in items))
                rows.append(f'| [{md_escape_cell(title_of(items, lang))}](kb:reference/{c["id"]}) | {md_escape_cell(vals)} | {md_escape_cell(os_)} |')
            b.append('\n'.join(rows) + '\n')
            write(os.path.join(KB, lang, 'reference', area + '.md'), '\n'.join(b), written)
        # the reference index
        meta = {'id': 'index', 'title': 'Справочник изменений' if ru else 'Reference of changes', 'section': 'reference',
                'order': 0, 'summary': ('Каждое изменение плейбука: что, значение, опция, зачем, где задано, как проверяется и как вернуть.' if ru
                                        else 'Every change of the playbook: what, the value, the option, why, where it is set, how Check verifies it and how it is undone.'),
                'sources': ['playbook/Executables/expected.json'], 'generated': True}
        b = [front(meta)]
        b.append(('Одна карточка на изменение. Карточки создаются из файлов задач плейбука и `expected.json` скриптом `tools/gen-kb.py`, поэтому всегда совпадают с тем, что реально делает установка.' if ru
                  else 'One card per change. The cards are generated from the playbook task files and `expected.json` by `tools/gen-kb.py`, so they always match what the install really does.') + '\n')
        rows = ['| Раздел | Карточек | Что внутри |' if ru else '| Area | Cards | What is inside |', '|---|---|---|']
        for area in AREAS:
            rows.append(f'| [{AREA_TITLE[area][1 if ru else 0]}](kb:reference/{area}) | {len(by_area[area])} | {AREA_SUMMARY[area][1 if ru else 0]} |')
        b.append('\n'.join(rows) + '\n')
        write(os.path.join(KB, lang, 'reference', 'index.md'), '\n'.join(b), written)
    return cards


# ---------------------------------------------------------------------------------------------------------------- check


def ps_args(s):
    """Split the arguments of one PowerShell command call (quotes, $(...), (...), $var)."""
    args = []
    i = 0
    n = len(s)
    while i < n:
        while i < n and s[i] in ' \t':
            i += 1
        if i >= n or s[i] in '};' or s.startswith('}', i):
            break
        start = i
        depth = 0
        while i < n:
            ch = s[i]
            if ch == "'":
                i += 1
                while i < n:
                    if s[i] == "'" and i + 1 < n and s[i + 1] == "'":
                        i += 2
                        continue
                    if s[i] == "'":
                        break
                    i += 1
            elif ch == '"':
                i += 1
                while i < n and s[i] != '"':
                    if s[i] == '`':
                        i += 1
                    i += 1
            elif ch in '({[':
                depth += 1
            elif ch in ')}]':
                if depth == 0:
                    break
                depth -= 1
            elif ch in ' \t;' and depth == 0:
                break
            i += 1
        tok = s[start:i]
        if i < n and s[i] == "'" or (i < n and s[i] == '"'):
            i += 1
            tok = s[start:i]
        args.append(tok)
        if i < n and s[i] in ';}' and depth == 0:
            break
    return args


def ps_literal(tok):
    """(text, is_literal) of a token: a quoted string with its $ parts as <name>."""
    if len(tok) >= 2 and tok[0] == "'" and tok[-1] == "'":
        return tok[1:-1].replace("''", "'"), True
    if len(tok) >= 2 and tok[0] == '"' and tok[-1] == '"':
        t = tok[1:-1]
        t = re.sub(r'\$\(([^()]|\([^()]*\))*\)', lambda m: '<' + (re.findall(r'[A-Za-z_][A-Za-z0-9_]*', m.group(0)) or ['x'])[-1] + '>', t)
        t = re.sub(r'\$\{?([A-Za-z_][A-Za-z0-9_:]*)\}?', lambda m: '<' + m.group(1).split(':')[-1] + '>', t)
        t = t.replace('`"', '"').replace('``', '`')
        return t, True
    return tok, False


CHECK_AREA_ID = {
    'Domain OS': 'dos', 'Expected changes': 'changes', 'Script results': 'scripts', 'Domain OS data folder': 'folder',
    'Undo Domain OS': 'undo', 'Domain OS scheduled tasks': 'tasks', 'Installed version and logs': 'install',
    'Good to know': 'notes', 'Security': 'security', 'Third-party tweaks': 'tweaks', 'Windows health': 'health',
    'Hardware and stability': 'hardware',
}


def build_check(texts, written):
    with open(CHECK_PS1, encoding='utf-8-sig') as f:
        lines = f.read().splitlines()
    kinds = {}
    korder = []
    areas = {}
    whats = {}
    for no, l in enumerate(lines, 1):
        for var in ('area', 'sarea'):
            m = re.match(r'\s*\$' + var + r"\s*=\s*'([^']*)'", l)
            if m:
                areas[var] = m.group(1)
        m = re.search(r'\$what\s*=\s*("[^"]*"|\'[^\']*\')', l)
        if m:
            whats['what'] = ps_literal(m.group(1))[0]
        for m in re.finditer(r'\bAdd-(Result|Difference)\s+', l):
            if l.lstrip().startswith('function'):
                continue
            a = ps_args(l[m.end():])
            if len(a) < 3:
                continue
            st, area_t, what_t = a[0], a[1], a[2]
            if st.startswith("'"):
                stv = ps_literal(st)[0]
                if stv not in ('WARN', 'FAIL'):
                    continue
                statuses = [stv]
            elif st == '$st':
                statuses = ['WARN', 'FAIL']
            elif st.startswith('$bad') or st.startswith('(Get-Bad'):
                statuses = ['WARN', 'FAIL'] if st.startswith('$bad') else ['FAIL']
            else:
                continue
            if area_t.startswith("'"):
                area = ps_literal(area_t)[0]
            elif area_t.lstrip('$') in areas:
                area = areas[area_t.lstrip('$')]
            else:
                area = 'Domain OS'
            if what_t == '$what':
                what = whats.get('what', '<item>')
            else:
                what, lit = ps_literal(what_t.replace('$what', whats.get('what', '<item>')))
                if not lit:
                    what = '<' + (re.findall(r'[A-Za-z_][A-Za-z0-9_]*', what_t) or ['item'])[-1] + '>'
                what = what.replace('$what', whats.get('what', '<item>'))
            expected = ps_literal(a[3])[0] if len(a) > 3 and a[3].startswith(("'", '"')) else ''
            advice = ''
            if len(a) > 6:
                advice, lit = ps_literal(a[6])
                if not lit:
                    advice = ''
            if m.group(1) == 'Difference':
                advice = ''
            wslug = slug(what, 48)
            if re.fullmatch(r'<[^<>]*>', what.strip()) and advice:   # only a variable: name it by its advice
                wslug = slug(' '.join(advice.split()[:5]), 48)
            kid = CHECK_AREA_ID.get(area, slug(area, 16)) + '-' + wslug
            if kid not in kinds:
                kinds[kid] = {'id': kid, 'area': area, 'what': what, 'variants': [], 'lines': []}
                korder.append(kid)
            k = kinds[kid]
            k['lines'].append(no)
            for s in statuses:
                v = (s, expected, advice)
                if v not in k['variants']:
                    k['variants'].append(v)
    data = {e['id']: e for e in load_json(os.path.join(I18N, 'check.json'), [])}
    missing = []
    area_order = []
    for kid in korder:
        a = kinds[kid]['area']
        if a not in area_order:
            area_order.append(a)
    AREA_RU = {
        'Domain OS': 'Domain OS', 'Expected changes': 'Изменения плейбука', 'Script results': 'Результаты скриптов',
        'Domain OS data folder': 'Папка данных Domain OS', 'Undo Domain OS': 'Откат Domain OS',
        'Domain OS scheduled tasks': 'Задачи Domain OS', 'Installed version and logs': 'Версия и журналы',
        'Good to know': 'Полезно знать', 'Security': 'Безопасность', 'Third-party tweaks': 'Чужие твики',
        'Windows health': 'Состояние Windows', 'Hardware and stability': 'Железо и стабильность',
    }
    for lang in LANGS:
        ru = lang == 'ru'
        rows = ['| Область | Результат | Статус |' if ru else '| Area | Result | Status |', '|---|---|---|']
        for n, kid in enumerate(korder, 1):
            k = kinds[kid]
            d = data.get(kid, {})
            if not d and lang == 'en':
                missing.append({'id': kid, 'area': k['area'], 'what': k['what'],
                                'variants': [list(v) for v in k['variants']], 'lines': k['lines']})
            title = d.get('title_ru' if ru else 'title_en') or k['what']
            stats = '/'.join(sorted({v[0] for v in k['variants']}, key=lambda x: ('WARN', 'FAIL').index(x)))
            area_t = AREA_RU.get(k['area'], k['area']) if ru else k['area']
            meaning = d.get('meaning_ru' if ru else 'meaning_en') or (
                '*(Описание ещё не написано.)*' if ru else '*(No description yet.)*')
            summary = first_sentence(meaning) if d else (f'{area_t}: {title}')
            meta = {'id': kid, 'title': title, 'section': 'check', 'area': slug(k['area']), 'order': n * 10,
                    'summary': summary, 'sources': [f'playbook/Executables/Check-DomainOS.ps1:{x}' for x in k['lines']], 'generated': True}
            b = [front(meta)]
            b.append(('**Область проверки:** ' if ru else '**Check area:** ') + area_t + '  \n' +
                     ('**Статус:** ' if ru else '**Status:** ') + stats + '  \n' +
                     ('**Строка отчёта:** ' if ru else '**Report line:** ') + code(k['what']) + '\n')
            b.append('## ' + ('Что это значит' if ru else 'What it means') + '\n\n' + meaning + '\n')
            fixes = []
            if ru and d.get('fix_ru'):
                fixes.append(d['fix_ru'])
            elif not ru and d.get('fix_en'):
                fixes.append(d['fix_en'])
            else:
                for v in k['variants']:
                    if v[2]:
                        fixes.append(f'{v[0]}: ' + v[2] if len(k['variants']) > 1 else v[2])
                if ru and fixes and not d.get('fix_ru'):
                    fixes.append('*(Перевод совета ещё не готов: выше текст проверки на английском.)*')
            if not fixes:
                fixes.append(d.get('fix_ru' if ru else 'fix_en') or (
                    'Установите Domain OS снова через Domain OS Setup (`DomainOS-Setup.exe --silent` ставит заново с опциями этого ПК): это возвращает то, что задал плейбук. Если это ваш собственный выбор, ничего делать не нужно.' if ru
                    else 'Install Domain OS again with Domain OS Setup (`DomainOS-Setup.exe --silent` installs again with the options of this PC): it puts back what the playbook sets. If it is your own choice, nothing to do.'))
            b.append('## ' + ('Что делать' if ru else 'What to do') + '\n\n' + '\n\n'.join(fixes) + '\n')
            exp = [v[1] for v in k['variants'] if v[1]]
            if exp:
                b.append('## ' + ('Ожидается' if ru else 'Expected') + '\n\n' + ', '.join(code(x) for x in dict.fromkeys(exp)) + '\n')
            b.append('## ' + ('Источник' if ru else 'Source') + '\n\n' +
                     (f'`playbook/Executables/Check-DomainOS.ps1`, строки {", ".join(map(str, k["lines"]))}. Страница создана скриптом `tools/gen-kb.py`.' if ru
                      else f'`playbook/Executables/Check-DomainOS.ps1`, lines {", ".join(map(str, k["lines"]))}. This page is generated by `tools/gen-kb.py`.') + '\n')
            write(os.path.join(KB, lang, 'check', kid + '.md'), '\n'.join(b), written)
            rows.append(f'| {area_t} | [{md_escape_cell(title)}](kb:check/{kid}) | {stats} |')
        meta = {'id': 'index', 'title': 'Результаты проверки' if ru else 'Check results', 'section': 'check', 'order': 0,
                'summary': ('Что значит каждый WARN и FAIL проверки Domain OS и что с ним делать.' if ru
                            else 'What each WARN and FAIL of the Domain OS check means and what to do about it.'),
                'sources': ['playbook/Executables/Check-DomainOS.ps1'], 'generated': True}
        b = [front(meta)]
        b.append(('Проверка (раздел «Проверка» в Domain OS Setup) только читает и ничего не меняет. Статусы: PASS как ожидалось, INFO для сведения, SKIP нет на этом ПК или не выбрано, WARN стоит посмотреть (не сбой Domain OS), FAIL отличается от того, что задал Domain OS, или сломано. Здесь одна страница на каждый вид WARN и FAIL.' if ru
                  else 'The check (the Check section of Domain OS Setup) only reads and changes nothing. Statuses: PASS as expected, INFO for your information, SKIP not on this PC or not chosen, WARN worth a look (not a Domain OS failure), FAIL differs from what Domain OS set, or broken. One page per kind of WARN and FAIL.') + '\n')
        b.append('\n'.join(rows) + '\n')
        write(os.path.join(KB, lang, 'check', 'index.md'), '\n'.join(b), written)
    return korder, missing


# ------------------------------------------------------------------------------------------------------------- versions


def setup_era(date):
    """True for a version installed with Domain OS Setup (dated 15.12.2026 or later): listed by date, see build_versions."""
    m = re.match(r'(\d\d)\.(\d\d)\.(\d{4})', date)
    return bool(m) and (m.group(3), m.group(2), m.group(1)) >= ('2026', '12', '15')


def build_versions(written):
    counts = {}
    for lang, fn in (('en', 'CHANGELOG.md'), ('ru', 'CHANGELOG.ru.md')):
        ru = lang == 'ru'
        with open(os.path.join(ROOT, fn), encoding='utf-8') as f:
            text = f.read()
        part = None
        entries = []
        cur = None
        for line in text.splitlines():
            m2 = re.match(r'^## (.+)$', line)
            m3 = re.match(r'^### (.+)$', line)
            if m2:
                t = m2.group(1).strip().lower()
                part = 'toolbox' if 'toolbox' in t else 'setup' if 'setup' in t else 'playbook'
                cur = None
                continue
            if m3 and part:
                cur = {'part': part, 'head': m3.group(1).strip(), 'body': []}
                entries.append(cur)
                continue
            if cur is not None:
                cur['body'].append(line)
        rows = ['| Версия | Часть | Кратко |' if ru else '| Version | Part | In short |', '|---|---|---|']
        for n, e in enumerate(entries, 1):
            ver = e['head'].split(' ')[0]
            date = e['head'][len(ver):].strip(' ()')
            vid = f'{e["part"]}-{slug(ver)}'
            body = '\n'.join(e['body']).strip()
            # relative links of the changelog point into the repository
            body = re.sub(r'\]\((?!https?:|#|kb:)([^)]+)\)', lambda m: '](' + REPO_URL + m.group(1) + ')', body)
            first = re.sub(r'\*\*|`', '', body.split('\n')[0].lstrip('- ').strip())
            part_t = {'playbook': 'Плейбук' if ru else 'Playbook', 'toolbox': 'Toolbox', 'setup': 'Setup'}[e['part']]
            title = f'{part_t} {ver}' + (f' ({date})' if date else '')
            label = ver
            if e['part'] in ('setup', 'playbook') and setup_era(date):
                # 24.12.2026 (owner): Domain OS Setup is named without version numbers, its own or the playbook's; the
                # entries are told apart by date. Numbers of new versions are news, not documentation.
                part_t = 'Domain OS Setup' if e['part'] == 'setup' else ('Изменения Windows' if ru else 'Changes of Windows')
                title, label = f'{part_t} ({date})', date.split(',')[0]
            meta = {'id': vid, 'title': title, 'section': 'versions', 'area': e['part'], 'order': n * 10,
                    'summary': first_sentence(first), 'sources': [fn], 'generated': True}
            write(os.path.join(KB, lang, 'versions', vid + '.md'), front(meta) + '\n' + body + '\n', written)
            rows.append(f'| [{label}](kb:versions/{vid}) | {part_t} | {md_escape_cell(first_sentence(first))} |')
        meta = {'id': 'index', 'title': 'Версии' if ru else 'Versions', 'section': 'versions', 'order': 0,
                'summary': ('История изменений плейбука, Setup и Toolbox по версиям.' if ru else 'History of changes of the playbook, Setup and Toolbox, by version.'),
                'sources': [fn], 'generated': True}
        intro = ('Здесь то, что делали прошлые версии и когда это изменилось. Текущее поведение описано в справочнике изменений.' if ru
                 else 'What earlier versions did and when it changed. The current behaviour is in the reference of changes.')
        write(os.path.join(KB, lang, 'versions', 'index.md'), front(meta) + '\n' + intro + '\n\n' + '\n'.join(rows) + '\n', written)
        counts[lang] = len(entries)
    return counts


# ----------------------------------------------------------------------------------------------------------------- main


def main():
    show_missing = '--missing' in sys.argv
    with open(EXPECTED, encoding='utf-8') as f:
        manifest = json.load(f)
    opts = load_options()
    why = Texts(os.path.join(I18N, 'why.json'))
    for lang in LANGS:
        for sec in GENERATED:
            p = os.path.join(KB, lang, sec)
            if os.path.isdir(p):
                shutil.rmtree(p)
    written = []
    cards = build_reference(manifest, opts, why, written)
    korder, check_missing = build_check(why, written)
    vcounts = build_versions(written)
    per_area = {}
    for c in cards:
        per_area[c['area']] = per_area.get(c['area'], 0) + 1
    print(f'gen-kb: {len(cards)} reference cards per language ' +
          ', '.join(f'{a} {per_area.get(a, 0)}' for a in AREAS))
    print(f'gen-kb: {len(korder)} check pages, versions en {vcounts["en"]} ru {vcounts["ru"]}; {len(written)} files written')
    stale = sorted(set(why.entries) - why.used)
    if why.missing or check_missing or stale:
        print(f'gen-kb: {len(why.missing)} text block(s) without a translation, {len(check_missing)} check page(s) without a description, {len(stale)} unused entr(ies) in why.json')
    if show_missing:
        print(json.dumps({'why': [{'src': s, 'en': '', 'ru': ''} for s in why.missing],
                          'check': check_missing, 'unused_why': stale}, ensure_ascii=False, indent=1))


if __name__ == '__main__':
    main()
