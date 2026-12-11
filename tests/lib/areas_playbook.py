"""Areas A-F and I of tests/run-all.py: the playbook itself (conf, YAML, Undo consistency, PowerShell, Pester, pages,
built archive)."""
import copy, glob, ntpath, hashlib, json, os, re, shutil, subprocess, sys, tempfile
import xml.etree.ElementTree as ET

import ame
from framework import PASS, FAIL, SKIP, INFO

A, B, C, D, E, F, I = ('A playbook.conf', 'B YAML tasks', 'C Undo consistency', 'D PowerShell static',
                       'E Pester (scripts run)', 'F Guide pages', 'I built .apbx')


def rel(ctx, p):
    return os.path.relpath(p, ctx.repo)


# =================================================================================================================
# A. playbook.conf
# =================================================================================================================
def area_A(R, ctx):
    pb = ctx.pb
    R.check(A, 'playbook.conf is well-formed XML with the expected elements', [] if pb.conf.version else ['no <Version>'])
    for p in ame.check_conf(pb.conf):
        pass
    probs = ame.check_conf(pb.conf)
    groups = {'version / title / name / UniqueId': ('Version', 'Title', 'Name', 'UniqueId'),
              'SupportedBuilds (25H2 + 26H2 only)': ('SupportedBuilds',),
              'feature pages: at most 4 options, description 50-85 characters': ('page', 'option name', 'has no <Text>', 'is used'),
              'UseKernelDriver false (memory integrity stays on)': ('UseKernelDriver',),
              'uac-no-prompt is off by default': ('uac-no-prompt',)}
    used = set()
    for name, keys in groups.items():
        mine = [p for p in probs if any(k in p for k in keys)]
        used.update(mine)
        R.check(A, name, mine)
    R.check(A, 'no other playbook.conf problem', [p for p in probs if p not in used])
    # every option does something
    refs = set()
    for a in pb.actions():
        for r_ in ame.option_refs(a):
            refs.add(r_.lstrip('!'))
    real = {o for a in pb.actions() if not a.file.endswith('options.yml') for r_ in ame.option_refs(a) for o in [r_.lstrip('!')]}
    R.check(A, 'every option of playbook.conf is used by at least one action (outside options.yml)',
            [f'option "{n}" is offered but no action uses it' for n in pb.conf.option_names() if n not in real])
    R.ok(A, 'Description / ProgressText do not promise removed features (no "Ultra", no placebo claims)',
         not re.search(r'\bultra\b|timer resolution|MMCSS', pb.conf.text, re.I), 'playbook.conf mentions Ultra / timer / MMCSS')
    # negative self-tests: the checker finds broken confs
    base = pb.conf.text

    def mutated(fn):
        return ame.check_conf(ame.Conf(fn(base)))
    cases = [
        ('5 options on a page', lambda t: t.replace('</Options>', '<CheckboxOption><Text>x</Text><Name>x1</Name></CheckboxOption>' * 5 + '</Options>', 1), 'options (max 4)'),
        ('short page description', lambda t: re.sub(r'Description="[^"]*"', 'Description="too short"', t, 1), 'description has'),
        ('Title without version', lambda t: re.sub(r'<Title>[^<]*</Title>', '<Title>Domain OS</Title>', t), '<Title>'),
        ('kernel driver on', lambda t: t.replace('<UseKernelDriver>false', '<UseKernelDriver>true'), 'UseKernelDriver'),
        ('24H2 supported', lambda t: t.replace('<string>26200</string>', '<string>26100</string>'), 'SupportedBuilds'),
        ('duplicate option name', lambda t: t.replace('<Name>ui-no-notifications</Name>', '<Name>taskbar-clean</Name>'), 'used 2 times'),
        ('uac-no-prompt on by default', lambda t: re.sub(r'<CheckboxOption IsChecked="false">(\s*<Text>[^<]*</Text>\s*<Name>uac-no-prompt)', r'<CheckboxOption>\1', t), 'uac-no-prompt'),
        ('bad version', lambda t: re.sub(r'<Version>[^<]*</Version>', '<Version>2.1</Version>', t), 'Version'),
    ]
    bad = []
    for name, fn, expect in cases:
        out = mutated(fn)
        if not any(expect in p for p in out):
            bad.append(f'the checker did not report "{name}" (expected a message with "{expect}", got {out[:3]})')
    R.check(A, f'self-test: the conf checker catches {len(cases)} kinds of broken playbook.conf', bad)
    try:
        ET.fromstring(b'<Playbook><Version>1</Version>')
        R.add(A, 'self-test: malformed XML is refused', FAIL, 'ElementTree accepted broken XML')
    except ET.ParseError:
        R.add(A, 'self-test: malformed XML is refused', PASS)
    # expected.json and options.yml of the final check (another work package): consistent with the conf when present
    exp = os.path.join(pb.exe, 'expected.json')
    if os.path.exists(exp):
        try:
            e = json.load(open(exp, encoding='utf-8-sig'))
            probs = []
            if e.get('version') != pb.conf.version:
                probs.append(f'Executables/expected.json: version {e.get("version")} but playbook.conf is {pb.conf.version} (run tools/gen-expected.py)')
            eo = {o['name']: o.get('default') for o in e.get('options', [])}
            co = {o['name']: o['checked'] for o in pb.conf.options()}
            if set(eo) != set(co):
                probs.append(f'expected.json options differ from playbook.conf: only in expected {sorted(set(eo) - set(co))}, only in conf {sorted(set(co) - set(eo))}')
            for n in set(eo) & set(co):
                if eo[n] is not None and bool(eo[n]) != co[n]:
                    probs.append(f'expected.json: option {n} default {eo[n]} but playbook.conf IsChecked={co[n]}')
            R.check(A, 'expected.json matches playbook.conf (version, options, defaults)', probs)
        except Exception as ex:
            R.add(A, 'expected.json matches playbook.conf (version, options, defaults)', FAIL, f'expected.json does not parse: {ex}')
        gen = os.path.join(ctx.repo, 'tools', 'gen-expected.py')
        if os.path.exists(gen):
            R.run(A, 'expected.json is current: tools/gen-expected.py on a copy produces the same manifest', _gen_expected_current, ctx, gen, exp)
    else:
        R.add(A, 'expected.json matches playbook.conf', SKIP, 'Executables/expected.json is not there (final check not added yet)')
    ymlopt = [k for k in pb.docs if k.replace('\\', '/').endswith('Tasks/options.yml')]
    if ymlopt:
        acts = [a for a in pb.actions() if a.file == ymlopt[0]]
        probs = []
        vals = [a for a in acts if a.tag == '!registryValue']
        names = [str(a.get('value')) for a in vals]
        for n in pb.conf.option_names():
            if names.count(n) != 1:
                probs.append(f'{ymlopt[0]}: option {n} recorded {names.count(n)} times (expected once)')
        for a in vals:
            if str(a.get('option')) != str(a.get('value')):
                probs.append(f'{a.where()}: records "{a.get("value")}" but is gated by option {a.get("option")!r}')
            if not str(a.get('path', '')).startswith('HKLM\\SOFTWARE\\Domain OS\\'):
                probs.append(f'{a.where()}: options are recorded outside HKLM\\SOFTWARE\\Domain OS')
        for a in acts:
            if a.tag not in ('!registryValue', '!registryKey'):
                probs.append(f'{a.where()}: options.yml must only record options, has {a.tag}')
        R.check(A, 'Tasks/options.yml records every option of playbook.conf exactly once, under HKLM\\SOFTWARE\\Domain OS', probs)
    else:
        R.add(A, 'Tasks/options.yml records every option', SKIP, 'Configuration/Tasks/options.yml is not there')


def _gen_expected_current(ctx, gen, exp):
    with tempfile.TemporaryDirectory() as t:
        os.makedirs(os.path.join(t, 'tools'))
        shutil.copy(gen, os.path.join(t, 'tools'))
        shutil.copytree(ctx.pb.root, os.path.join(t, 'playbook'), ignore=shutil.ignore_patterns('DomainScheduler.exe', 'Wallpaper'))
        r = subprocess.run([sys.executable, os.path.join(t, 'tools', 'gen-expected.py')], capture_output=True, text=True, timeout=120)
        assert r.returncode == 0, f'gen-expected.py failed (exit {r.returncode}): {(r.stdout + r.stderr)[-800:]}'
        new = json.load(open(os.path.join(t, 'playbook', 'Executables', 'expected.json'), encoding='utf-8-sig'))
        old = json.load(open(exp, encoding='utf-8-sig'))
        for d in (new, old):
            for k in ('generated', 'sha256', 'source', 'hash'):
                d.pop(k, None)
        assert new == old, 'Executables/expected.json is out of date: run python3 tools/gen-expected.py (it differs from what the task files give)'


# =================================================================================================================
# B. YAML task files
# =================================================================================================================
def area_B(R, ctx):
    pb = ctx.pb
    R.check(B, 'every YAML file parses (AME tags, no duplicate keys)', pb.errors)
    names = set(pb.conf.option_names())
    builds = set(pb.conf.builds)
    main = pb.docs.get(os.path.join('Configuration', 'main.yml'))
    probs = []
    if not isinstance(main, dict):
        probs.append('Configuration/main.yml is missing or not a mapping')
    else:
        for k in ('title', 'description', 'actions'):
            if k not in main:
                probs.append(f'main.yml has no "{k}"')
        if str(main.get('privilege', '')).lower() not in ('trustedinstaller', ''):
            probs.append(f'main.yml privilege "{main.get("privilege")}"')
    for relp, d in pb.docs.items():
        if not isinstance(d, dict) or not isinstance(d.get('actions'), list):
            probs.append(f'{relp}: no "actions" list')
            continue
        for k in d:
            if k not in ('title', 'description', 'actions', 'privilege', 'features'):
                probs.append(f'{relp}: unknown top-level key "{k}"')
        for a in d['actions']:
            if not isinstance(a, ame.Action):
                probs.append(f'{relp}: an action without an AME tag: {str(a)[:80]}')
    R.check(B, 'every file has title/description/actions and every action is tagged', probs)
    acts = pb.actions()
    groups = {}
    for a in acts:
        for p in ame.check_action(a, names, builds):
            groups.setdefault(a.tag, []).append(p)
    for tag in sorted({a.tag for a in acts} | set(groups)):
        n = sum(1 for a in acts if a.tag == tag)
        R.check(B, f'{tag}: schema, required fields and values ({n} actions)', groups.get(tag, []))
    R.check(B, 'every option: / options: refers to an option of playbook.conf',
            [p for g in groups.values() for p in g if 'option' in p and 'not an option' in p] or [])
    # !task includes
    probs, reached = [], set()

    def walk(relp, depth=0):
        d = pb.docs.get(relp)
        if not isinstance(d, dict) or depth > 5:
            return
        for a in d.get('actions') or []:
            if getattr(a, 'tag', '') == '!task':
                tp = pb.task_path(a)
                r_ = os.path.relpath(tp, pb.root)
                if not os.path.isfile(tp):
                    probs.append(f'{a.where()}: !task path {a.get("path")} does not exist')
                elif '/' in str(a.get('path')):
                    probs.append(f'{a.where()}: !task path uses "/" (AME paths use backslashes)')
                else:
                    if r_ in reached:
                        probs.append(f'{a.where()}: {r_} is included twice')
                    reached.add(r_)
                    walk(r_, depth + 1)
    walk(os.path.join('Configuration', 'main.yml'))
    R.check(B, 'every !task path exists and is included once', probs)
    R.check(B, 'every task file is reached from main.yml (no forgotten file that Save-State still reads)',
            [f'{r_} is not included by main.yml' for r_ in pb.docs if r_ != os.path.join('Configuration', 'main.yml') and r_ not in reached])
    # !run actions
    probs, argprobs = [], []
    for a in acts:
        if a.tag != '!run':
            continue
        inv = ame.ps_invocation(a)
        exe = str(a.get('exe', ''))
        if 'powershell' in exe.lower():
            if exe != ame.PS_EXE:
                probs.append(f'{a.where()}: PowerShell must be started by its full path {ame.PS_EXE}, not "{exe}"')
            args = str(a.get('args', ''))
            for flag in ('-NoProfile', '-NonInteractive', '-ExecutionPolicy Bypass'):
                if flag not in args:
                    probs.append(f'{a.where()}: powershell.exe without {flag}')
            if not inv:
                probs.append(f'{a.where()}: powershell.exe without -File "<script>"')
                continue
            script, params, _ = inv
            if script.startswith('.\\'):
                if a.get('exeDir') is not True:
                    probs.append(f'{a.where()}: relative script {script} needs exeDir: true')
                path = os.path.join(pb.exe, script[2:].replace('\\', '/'))
                if not os.path.isfile(path):
                    probs.append(f'{a.where()}: {script} is not in Executables')
                    continue
                info = ctx.static.get(path)
                if info is None:
                    argprobs.append(f'{a.where()}: no static info for {script}')
                    continue
                declared = {p['name'].lower(): p for p in info['params']}
                for pn, pv in params:
                    d = declared.get(pn.lower())
                    if not d:
                        argprobs.append(f'{a.where()}: {script} has no parameter -{pn} (declared: {sorted(declared) or "none"})')
                    elif d['type'].lower() in ('switch', 'switchparameter') and pv is not None:
                        argprobs.append(f'{a.where()}: -{pn} is a switch but gets the value "{pv}"')
                    elif d['type'].lower() not in ('switch', 'switchparameter') and pv is None:
                        argprobs.append(f'{a.where()}: -{pn} needs a value')
                    elif d['set'] and pv is not None and pv.lower() not in [x.lower() for x in d['set']]:
                        argprobs.append(f'{a.where()}: -{pn} {pv} is not one of {d["set"]}')
                given = {p.lower() for p, _ in params}
                for p in info['params']:
                    if p['mandatory'] and p['name'].lower() not in given:
                        argprobs.append(f'{a.where()}: {script} needs -{p["name"]} (mandatory) and does not get it')
                if params and not info['hasParamBlock']:
                    argprobs.append(f'{a.where()}: {script} gets parameters but has no param() block')
            else:
                probs.append(f'{a.where()}: script path {script} should be .\\<file> inside Executables')
        elif a.get('exeDir') and not re.search(r'[\\%]', exe) and os.path.exists(os.path.join(pb.exe, exe)):
            probs.append(f'{a.where()}: "{exe}" with exeDir also exists in Executables (would shadow the Windows program)')
    R.check(B, '!run: every script exists, full powershell.exe path, safe flags, exeDir', probs)
    R.check(B, '!run: arguments match the script\'s param() block (names, switches, ValidateSet, mandatory)', argprobs)
    # Halt on steps before any change
    order = []
    for a in (main or {}).get('actions', []):
        order.append(a)
    probs = []
    firsts = [a for a in order if a.tag == '!run'][:3]
    for a in firsts:
        h = {str(k): str(v).lower() for k, v in (a.get('handleExitCodes') or {}).items()}
        if not (str(a.get('errorAction', '')).lower() == 'halt' or 'halt' in h.values()):
            probs.append(f'{a.where()}: {ame.ps_invocation(a)[0] if ame.ps_invocation(a) else a.get("exe")} runs before any change and must halt the install when it fails')
    names_first = [ame.ps_invocation(a)[0] for a in firsts if ame.ps_invocation(a)]
    if names_first[:2] != ['.\\Test-Edition.ps1', '.\\Save-State.ps1']:
        probs.append(f'main.yml: the first scripts must be Test-Edition then Save-State, are {names_first}')
    idx_task = next((i for i, a in enumerate(order) if a.tag == '!task'), len(order))
    if not any(ame.ps_invocation(a) and 'Install-DomainOS.ps1' in ame.ps_invocation(a)[0] and '-Part Tools' in str(a.get('args')) for a in order[:idx_task]):
        probs.append('main.yml: Install-DomainOS.ps1 -Part Tools (the Undo tools) must run before the first task file')
    R.check(B, 'main.yml: edition check, state save and Undo tools run first and halt on failure', probs)
    R.check(B, 'no contradicting or duplicated actions for the same target under overlapping conditions', ame.check_contradictions(acts, ctx.pb.conf.radio_groups()))
    R.check(B, 'owner rules: Defender, SmartScreen, VBS/HVCI, TPM, Secure Boot untouched; SysMain on; Game Mode on; '
               'Win32PrioritySeparation 0x26; UAC no-prompt only behind uac-no-prompt', ame.check_forbidden(acts, pb.conf))
    _B_selftests(R, ctx, acts, names, builds)


def _B_selftests(R, ctx, acts, names, builds):
    """The validators must catch broken actions: each case is a YAML snippet and the text its report must contain."""
    cases = [
        ("!service: {name: 'X', operation: change, startup: 7}", 'startup 0-4'),
        ("!service: {name: 'X', startup: 4}", 'without operation'),
        ("!registryValue: {path: 'HKLM\\SOFTWARE\\X', value: 'V', data: '1', type: REG_DWROD}", 'not one of'),
        ("!registryValue: {path: 'HKLM\\SOFTWARE\\X', value: 'V', data: 'abc', type: REG_DWORD}", 'not a number'),
        ("!registryValue: {path: 'HKEY_LOCAL_MACHINE\\SOFTWARE\\X', value: 'V', data: '1', type: REG_DWORD}", 'must start with HKLM'),
        ("!registryValue: {path: 'HKLM\\SOFTWARE\\X', value: 'V', data: '1'}", 'without type'),
        ("!registryValue: {path: 'HKLM\\SOFTWARE\\X', value: 'V', data: '1', type: REG_DWORD, option: 'no-such-option'}", 'not an option'),
        ("!registryValue: {path: 'HKLM\\SOFTWARE\\X', value: 'V', data: '1', type: REG_DWORD, option: '!no-such'}", 'not an option'),
        ("!registryValue: {path: 'HKLM\\SOFTWARE\\X', value: 'V', data: '1', type: REG_DWORD, builds: ['26100']}", 'not a supported build'),
        ("!registryValue: {path: 'HKLM\\SOFTWARE\\X', value: 'V', data: '1', type: REG_DWORD, errorAction: Retry}", 'errorAction'),
        ("!registryValue: {path: 'HKLM\\SOFTWARE\\X', valeu: 'V', data: '1', type: REG_DWORD}", 'unknown field'),
        ("!run: {exe: 'x.exe', handleExitCodes: {'abc': Halt}}", 'not an exit-code expression'),
        ("!run: {exe: 'x.exe', handleExitCodes: {'!0': explode}}", 'handleExitCodes value'),
        ("!run: {exe: 'x.exe', runas: admin}", 'runas'),
        ("!run: {exe: 'x.exe', wait: 'yes'}", 'true/false'),
        ("!scheduledTask: {path: 'Microsoft\\Windows\\X'}", 'backslash'),
        ("!appx: {name: 'X', type: everything}", 'not one of'),
        ("!foo: {name: 'X'}", 'unknown action type'),
    ]
    bad = []
    for snippet, expect in cases:
        a = ame.load_yaml_text('actions:\n  - ' + snippet + '\n', '<selftest>')['actions'][0]
        out = ame.check_action(a, names, builds)
        if not any(expect in p for p in out):
            bad.append(f'not caught: {snippet}  (expected "{expect}", got {out})')
    R.check(B, f'self-test: the schema checker catches {len(cases)} kinds of broken actions', bad)
    forb = [
        ("!service: {name: 'SysMain', operation: change, startup: 4}", 'SysMain'),
        ("!service: {name: 'WinDefend', operation: change, startup: 4}", 'WinDefend'),
        ("!service: {name: 'DiagTrack', operation: delete}", 'deleting service'),
        ("!registryValue: {path: 'HKLM\\SYSTEM\\CurrentControlSet\\Control\\PriorityControl', value: 'Win32PrioritySeparation', data: '24', type: REG_DWORD}", 'Win32PrioritySeparation'),
        ("!registryValue: {path: 'HKCU\\Software\\Microsoft\\GameBar', value: 'AutoGameModeEnabled', data: '0', type: REG_DWORD}", 'Game Mode'),
        ("!registryValue: {path: 'HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\System', value: 'ConsentPromptBehaviorAdmin', data: '0', type: REG_DWORD}", 'uac-no-prompt'),
        ("!registryValue: {path: 'HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\System', value: 'EnableLUA', data: '0', type: REG_DWORD}", 'EnableLUA'),
        ("!registryValue: {path: 'HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows Defender', value: 'DisableAntiSpyware', data: '1', type: REG_DWORD}", 'Defender'),
        ("!registryValue: {path: 'HKLM\\SYSTEM\\CurrentControlSet\\Control\\DeviceGuard', value: 'EnableVirtualizationBasedSecurity', data: '0', type: REG_DWORD}", 'VBS'),
        ("!registryValue: {path: 'HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\System', value: 'EnableSmartScreen', data: '0', type: REG_DWORD}", 'SmartScreen'),
        ("!registryValue: {path: 'HKLM\\SYSTEM\\CurrentControlSet\\Control\\SecureBoot\\State', value: 'X', data: '0', type: REG_DWORD}", 'Secure Boot'),
        ("!scheduledTask: {path: '\\Microsoft\\Windows\\TPM\\Tpm-Maintenance', operation: disable}", 'TPM'),
        ("!scheduledTask: {path: '\\Microsoft\\Windows\\X\\Y', operation: delete}", 'deleting task'),
        ("!appx: {name: 'Microsoft.XboxIdentityProvider*'}", 'Xbox'),
        ("!run: {exe: 'powershell.exe', args: '-Command Set-MpPreference -DisableRealtimeMonitoring $true'}", 'Defender'),
        ("!run: {exe: '%SystemRoot%\\System32\\WindowsPowerShell\\v1.0\\powershell.exe', args: '-File \".\\Set-Hypervisor.ps1\"'}", '-Restore'),
    ]
    bad = []
    for snippet, expect in forb:
        a = ame.load_yaml_text('actions:\n  - ' + snippet + '\n', '<selftest>')['actions'][0]
        good = [x for x in acts if x.tag == '!registryValue' and str(x.get('value')).lower() in ('win32priorityseparation', 'autogamemodeenabled', 'allowautogamemode')]
        out = ame.check_forbidden(good + [a], ctx.pb.conf)
        if not any(expect in p for p in out):
            bad.append(f'not caught: {snippet} (expected "{expect}", got {out})')
    R.check(B, f'self-test: the safety rules catch {len(forb)} forbidden changes', bad)
    contra = [
        ("!service: {name: 'X', operation: change, startup: 4}\n  - !service: {name: 'X', operation: change, startup: 2}", 'contradicts'),
        ("!registryValue: {path: 'HKCU\\X', value: 'V', data: '0', type: REG_DWORD, option: 'taskbar-clean'}\n  - !registryValue: {path: 'HKCU\\X', value: 'V', data: '1', type: REG_DWORD}", 'contradicts'),
        ("!scheduledTask: {path: '\\A\\B', operation: disable}\n  - !scheduledTask: {path: '\\A\\B', operation: enable}", 'contradicts'),
        ("!registryValue: {path: 'HKCU\\X', value: 'V', data: '0', type: REG_DWORD}\n  - !registryValue: {path: 'HKCU\\X', value: 'V', data: '0', type: REG_DWORD}", 'duplicate'),
    ]
    ok_pairs = [
        "!registryValue: {path: 'HKCU\\X', value: 'V', data: '0', type: REG_DWORD, option: 'taskbar-clean'}\n  - !registryValue: {path: 'HKCU\\X', value: 'V', data: '1', type: REG_DWORD, option: '!taskbar-clean'}",
        "!registryValue: {path: 'HKCU\\X', value: 'V', data: 'a', type: REG_SZ, builds: ['26200']}\n  - !registryValue: {path: 'HKCU\\X', value: 'V', data: 'b', type: REG_SZ, builds: ['26300']}",
        "!service: {name: 'X', operation: stop}\n  - !service: {name: 'X', operation: change, startup: 4}",
    ]
    radio = ctx.pb.conf.radio_groups()
    bad = []
    for snippet, expect in contra:
        out = ame.check_contradictions(ame.load_yaml_text('actions:\n  - ' + snippet + '\n')['actions'])
        if not any(expect in p for p in out):
            bad.append(f'not caught: {snippet!r}')
    for snippet in ok_pairs:
        out = ame.check_contradictions(ame.load_yaml_text('actions:\n  - ' + snippet + '\n')['actions'])
        if out:
            bad.append(f'false alarm on exclusive conditions: {out}')
    # 2.5.8 radio page (the look): two options of one radio page are exclusive; an option and '!' of ANOTHER one are not
    pair = lambda o1, o2: ame.load_yaml_text(f"actions:\n  - !registryValue: {{path: 'HKCU\\\\X', value: 'V', data: '0', type: REG_DWORD, option: '{o1}'}}\n"
                                             f"  - !registryValue: {{path: 'HKCU\\\\X', value: 'V', data: '1', type: REG_DWORD, option: '{o2}'}}\n")['actions']
    if not radio or not any({'theme-dark', 'theme-light', 'theme-keep'} <= g for g in radio):
        bad.append(f'playbook.conf radio groups not found: {radio}')
    if ame.check_contradictions(pair('theme-dark', 'theme-light'), radio):
        bad.append('false alarm: theme-dark / theme-light are one radio page')
    if not ame.check_contradictions(pair('theme-dark', 'theme-light')):
        bad.append('without the radio groups theme-dark / theme-light must count as overlapping')
    if not ame.check_contradictions(pair('theme-dark', '!theme-keep'), radio):
        bad.append('not caught: theme-dark and !theme-keep both hold when Dark is chosen')
    R.check(B, 'self-test: contradiction check (4 conflicts caught, 3 exclusive pairs accepted, radio page options exclusive)', bad)


# =================================================================================================================
# C. Undo consistency
# =================================================================================================================
# registryKey actions that Undo does not restore through the saved state, and why (a new one fails until listed here)
KNOWN_KEY_ACTIONS = [
    (r'^HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Appx\\AppxAllUserStore\\Deprovisioned\\(.+)$', 'deprovisioned', 'Undo deletes it ($ours list in Undo-DomainOS.ps1)'),
    (r'^HKLM\\SOFTWARE\\Microsoft\\WindowsUpdate\\Orchestrator\\UScheduler_Oobe\\(DevHomeUpdate|CrossDeviceUpdate|OutlookUpdate)$', 'oobe', 'documented as not restored (Windows writes it again)'),
    (r'^HKLM\\SOFTWARE\\Domain OS\\Options$', 'own', 'Domain OS\'s own record of the chosen options'),
]
# registry values not captured by Save-State on purpose, each with its own handling
KNOWN_UNCAPTURED_VALUES = {
    ('HKCU\\Software\\Classes\\CLSID\\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\\InprocServer32', ''):
        ('classicMenu', 'the classic right-click menu: Save-State records classicMenu, Undo removes the key'),
}
# what each !run script changes and where Undo puts it back
RUN_UNDO = {
    'Test-Edition.ps1': None, 'Save-State.ps1': None, 'Install-DomainOS.ps1': 'Register-DomainOSCleanup', 'Restore-Defaults.ps1': None,
    'Set-Hypervisor.ps1': 'Set-Hypervisor.ps1', 'Set-TrkWks.ps1': None, 'Install-Runtimes.ps1': None,
    'Remove-OneDrive.ps1': 'OneDrive', 'Set-Wallpapers.ps1': 'Set-Wallpapers.ps1', 'Set-PowerPlan.ps1': 'Set-PowerPlan.ps1',
    'Remove-AppLeftovers.ps1': 'AppLeftovers', 'Set-StartPins.ps1': 'Set-StartPins.ps1', 'Set-Taskbar.ps1': 'Taskbar',
    'Check-DomainOS.ps1': None, 'powercfg.exe /hibernate off': 'hibernate', 'Set-DriveLabel.ps1': 'Set-DriveLabel.ps1', 'Set-DevicePower.ps1': 'Set-DevicePower.ps1', 'Set-Upkeep.ps1': 'Set-Upkeep.ps1', 'Set-KeepAfterUpdates.ps1': 'Set-KeepAfterUpdates.ps1', 'Set-ContextMenu.ps1': 'Set-ContextMenu.ps1', 'Set-Capabilities.ps1': 'Set-Capabilities.ps1', 'Set-Appearance.ps1': 'Set-Appearance.ps1', r'%SystemRoot%\System32\rundll32.exe fthsvc.dll,FthSysprepSpecialize': None,  # clears FTH shims only; FTH itself is a registry value Undo restores
}


def area_C(R, ctx):
    pb = ctx.pb
    r = subprocess.run([ctx.pwsh, '-NoProfile', '-NonInteractive', '-File', os.path.join(ctx.tests, 'ps', 'Items.ps1'), pb.exe,
                        os.path.join(pb.cfg, 'Tasks')], capture_output=True, text=True, timeout=120, env=ctx.env)
    if r.returncode != 0:
        R.add(C, 'Get-DomainOSPlaybookItems / New-DomainOSAllowListLines run on the real task files', FAIL, (r.stdout + r.stderr)[-1500:])
        return
    R.add(C, 'Get-DomainOSPlaybookItems / New-DomainOSAllowListLines run on the real task files', PASS)
    d = json.loads(r.stdout)
    items = d['items'] or []
    allow = set(d['allow'] or [])
    tasks_dir_actions = [a for a in pb.actions() if a.file.replace('\\', '/').startswith('Configuration/Tasks/')]
    own = re.compile(r'^HKLM\\SOFTWARE\\Domain OS(\\|$)', re.I)
    have = {(i['kind'], i['path'], i['name']) for i in items}
    probs, own_captured = [], []
    for a in tasks_dir_actions:
        if a.tag == '!registryValue':
            key = ('R', str(a.get('path')), str(a.get('value')))
            if own.match(key[1]):
                if key in have:
                    own_captured.append(f'{a.where()}: Domain OS\'s own key {key[1]} is recorded by Save-State and allowed for Undo')
                continue
            if (key[1], key[2]) in KNOWN_UNCAPTURED_VALUES:
                continue
            if key not in have:
                probs.append(f'{a.where()}: {key[1]}\\{key[2]} is changed but Save-State does not record it (Get-DomainOSPlaybookItems misses the line)')
            elif f'R|{key[1]}|{key[2]}' not in allow:
                probs.append(f'{a.where()}: {key[1]}\\{key[2]} is recorded but not in the Undo allow-list')
        elif a.tag == '!service':
            if ('S', '', str(a.get('name'))) not in have or f'S|{a.get("name")}' not in allow:
                probs.append(f'{a.where()}: service {a.get("name")} is not recorded / allowed for Undo')
        elif a.tag == '!scheduledTask':
            if ('T', str(a.get('path')), '') not in have or f'T|{a.get("path")}' not in allow:
                probs.append(f'{a.where()}: task {a.get("path")} is not recorded / allowed for Undo')
    R.check(C, 'every registry value, service and task of the task files is recorded by Save-State and allowed for Undo', probs)
    R.check(C, 'Domain OS\'s own option record (HKLM\\SOFTWARE\\Domain OS) is not part of the saved Windows state', own_captured)
    # nothing extra: every item read by the regex is a real action (catches a regex matching commented or foreign text)
    real = set()
    for a in tasks_dir_actions:
        if a.tag == '!registryValue':
            real.add(('R', str(a.get('path')), str(a.get('value'))))
        elif a.tag == '!service':
            real.add(('S', '', str(a.get('name'))))
        elif a.tag == '!scheduledTask':
            real.add(('T', str(a.get('path')), ''))
    R.check(C, 'Save-State reads nothing that is not an action of the task files',
            [f'{k} is read by Get-DomainOSPlaybookItems but is not an action' for k in have - real])
    # special cases are really handled
    ss = open(os.path.join(pb.exe, 'Save-State.ps1'), encoding='utf-8-sig').read()
    un = open(os.path.join(pb.exe, 'Undo-DomainOS.ps1'), encoding='utf-8-sig').read()
    probs = []
    for (path, val), (marker, why) in KNOWN_UNCAPTURED_VALUES.items():
        if marker not in ss or marker not in un or '86ca1aa0-34aa-4e8b-a509-50c905bae2a2' not in un:
            probs.append(f'{path}\\{val}: expected handling "{marker}" ({why}) is missing in Save-State/Undo')
    R.check(C, 'values Save-State cannot read by name (default value of the classic-menu key) have their own handling', probs)
    # registryKey actions
    m = re.search(r'\$ours\s*=\s*@\(([^)]*)\)', un)
    ours = set(re.findall(r"'([^']+)'", m.group(1))) if m else set()
    probs = []
    for a in tasks_dir_actions:
        if a.tag != '!registryKey':
            continue
        p = str(a.get('path'))
        hit = None
        for rx, kind, why in KNOWN_KEY_ACTIONS:
            mm = re.match(rx, p, re.I)
            if mm:
                hit = (kind, mm)
                break
        if not hit:
            probs.append(f'{a.where()}: registryKey {p} ({a.get("operation", "delete (default)")}) is neither restored by Undo nor listed as known in tests/lib/areas_playbook.py')
        elif hit[0] == 'deprovisioned' and hit[1].group(1) not in ours:
            probs.append(f'{a.where()}: Deprovisioned\\{hit[1].group(1)} is added but Undo-DomainOS.ps1 does not delete it ($ours)')
    deprov_added = {re.match(KNOWN_KEY_ACTIONS[0][0], str(a.get('path'))).group(1) for a in tasks_dir_actions
                    if a.tag == '!registryKey' and re.match(KNOWN_KEY_ACTIONS[0][0], str(a.get('path')))}
    for o in sorted(ours - deprov_added):
        probs.append(f'Undo-DomainOS.ps1 $ours lists {o}, which no task file touches (stale)')
    if not ours:
        probs.append('Undo-DomainOS.ps1: the $ours list of Deprovisioned keys was not found')
    R.check(C, 'registryKey actions: Deprovisioned keys match Undo\'s $ours list, others are known and documented', probs)
    # !run scripts: each has a known undo story
    probs = []
    for a in pb.actions():
        if a.tag != '!run':
            continue
        inv = ame.ps_invocation(a)
        name = ntpath.basename(inv[0]) if inv else f'{a.get("exe")} {a.get("args", "")}'.strip()
        if name not in RUN_UNDO:
            probs.append(f'{a.where()}: {name} changes the system but has no entry in RUN_UNDO (tests/lib/areas_playbook.py): how does Undo put it back?')
        elif RUN_UNDO[name] and RUN_UNDO[name] not in un:
            probs.append(f'{a.where()}: {name}: Undo-DomainOS.ps1 does not contain "{RUN_UNDO[name]}"')
    R.check(C, 'every script step has a matching part in Undo-DomainOS.ps1 (or is documented as not needing one)', probs)
    # legacy lists
    ls, lt, lr = d['legacyServices'] or [], d['legacyTasks'] or [], d['legacyRegistry'] or []
    probs = []
    for name, lst in (('services', ls), ('tasks', lt)):
        if len(set(x.lower() for x in lst)) != len(lst):
            probs.append(f'legacy {name} list has duplicates')
    for s in ls:
        if not re.fullmatch(r'[\w.\-]+', s):
            probs.append(f'legacy service "{s}" is not a plain name')
        if s.lower() in ame.FORBIDDEN_SERVICES or s.lower() == 'sysmain':
            probs.append(f'legacy service {s} is protected')
    for t in lt:
        if not t.startswith('\\Microsoft\\Windows\\'):
            probs.append(f'legacy task "{t}" is not under \\Microsoft\\Windows\\')
    for x in lr:
        if len(x) != 2 or not re.match(r'(HKLM|HKCU)\\', x[0]) or not x[1]:
            probs.append(f'legacy registry entry {x} is malformed')
    cur_s = {str(a.get('name')).lower() for a in tasks_dir_actions if a.tag == '!service'}
    cur_t = {str(a.get('path')).lower() for a in tasks_dir_actions if a.tag == '!scheduledTask'}
    cur_r = {(str(a.get('path')).lower(), str(a.get('value')).lower()) for a in tasks_dir_actions if a.tag == '!registryValue'}
    for s in ls:
        if s.lower() in cur_s:
            probs.append(f'legacy service {s} is also changed by the current task files: Restore-Defaults.ps1 would undo it on every install')
    for t in lt:
        if t.lower() in cur_t:
            probs.append(f'legacy task {t} is also changed by the current task files')
    for x in lr:
        if (x[0].lower(), x[1].lower()) in cur_r:
            probs.append(f'legacy value {x} is also changed by the current task files')
    R.check(C, 'legacy lists are sane: no duplicates, plain names, protected items absent, no overlap with current actions', probs)
    n_cur = len([x for x in allow if x.split('|')[0] in 'RST']) - len(ls) - len(lt) - len(lr)
    inst = open(os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), 'playbook', 'Executables', 'Install-DomainOS.ps1'), encoding='utf-8-sig').read()
    guard_on_tasks = 'Get-DomainOSPlaybookItems' in inst and '-lt 50' in inst and '$allow.Count -lt 50' not in inst
    R.ok(C, 'the install guard "< 50" counts the CURRENT task-file items only (not the legacy lists) and they are more than 50',
         n_cur >= 50 and guard_on_tasks,
         f'allow-list: {len(allow)} entries, {len(ls) + len(lt) + len(lr)} from the legacy lists, {n_cur} from the task files; '
         f'guard counts task-file items: {guard_on_tasks}')

    _C_full_removal(R, ctx)
    _C_dpc_256_idle_255(R, ctx, items, allow, d.get('legacyGuarded') or [])
    _C_service_disable_first_256(R, ctx)
    _C_cleanup_257(R, ctx, allow, d)
    _C_appearance_258(R, ctx, allow)


# 2.5.4 set long DPC thresholds in gaming.yml; 2.5.6 removed them (owner 2026-12-11: the re-test showed no effect on
# game threads or frames). PCs that had 2.5.4 / 2.5.5 keep the values until the next install: they are on the legacy
# registry list (DomainOS-Common.ps1) with the DWORD Domain OS wrote, so Restore-Defaults.ps1 puts back the saved state
# only while the value still holds 50 / 2, and Undo may still restore them from a saved state (allow-list).
# 2.5.4 also set idle promote / demote 100 / 100 in the Domain OS power plan; 2.5.5 removed it, the test asserts it
# stays gone.
DPC_KERNEL = 'HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Kernel'
DPC_VALUES = {'LongDpcRuntimeThreshold': 50, 'LongDpcQueueThreshold': 2}
IDLE_DISABLE = '5d76a2ca-e8c0-402f-a133-2158492d58ad'
IDLE_VALUES = {'7b224883-b3cc-4d79-819f-8374152cbe7c': 'IDLEPROMOTE', '4b92d758-5a24-4851-a470-815d78aee119': 'IDLEDEMOTE'}


def _C_dpc_256_idle_255(R, ctx, items, allow, guarded):
    pb = ctx.pb
    rd = lambda n: open(os.path.join(pb.exe, n), encoding='utf-8-sig').read()
    probs = []
    # not set by any task any more, not expected by Check, not in the Setup plan
    for name in DPC_VALUES:
        acts = [a for a in pb.actions() if str(a.get('value', '')).lower() == name.lower()]
        for a in acts:
            probs.append(f'{a.where()}: {a.tag} {name} (removed in 2.5.6, no task may set it)')
        if any(i['name'].lower() == name.lower() for i in items):
            probs.append(f'{name}: still read from the task files (Get-DomainOSPlaybookItems)')
        for fn in ('expected.json', 'setup-plan.json'):
            if name.lower() in rd(fn).lower():
                probs.append(f'{fn} still names {name} (run tools/gen-expected.py / tools/gen-setup.py)')
    # leftovers: on the legacy list with our DWORD, so Undo may restore them and the install removes them conditionally
    g = {(str(x[1]), str(x[0])): x[2] for x in guarded if len(x) == 3}
    for name, data in DPC_VALUES.items():
        if g.get((name, DPC_KERNEL)) != data:
            probs.append(f'{name}: not on $DomainOSLegacyRegistry as ({DPC_KERNEL}, {name}, {data})')
        if f'R|{DPC_KERNEL}|{name}' not in allow:
            probs.append(f'{name}: not in the Undo allow-list (a PC installed with 2.5.4 / 2.5.5 could not restore it)')
    rdf = '\n'.join(l for l in rd('Restore-Defaults.ps1').split('\n') if not l.lstrip().startswith('#'))
    m = re.search(r'\$guarded = @\(\$v\)\.Count -ge 3\n([\s\S]*?)\n        continue\n    \}', rdf)
    if '$values = @($DomainOSLegacyRegistry' not in rdf or not m:
        probs.append('Restore-Defaults.ps1: no guarded branch for legacy entries with a third element')
    else:
        blk = m.group(1)
        if not re.search(r"\$kind -ne 'DWord' -or \[int64\]\$now -ne \[int64\]\$v\[2\]\) \{[^\n]*continue \}", blk):
            probs.append('Restore-Defaults.ps1: the guarded branch does not skip a value that is not exactly our DWORD')
        if 'if ($null -eq $now) { continue }' not in blk:
            probs.append('Restore-Defaults.ps1: the guarded branch does not skip an absent value')
        if '$failed' in blk:
            probs.append('Restore-Defaults.ps1: a failure in the guarded branch counts as FAILED and would stop the install')
        if 'catch {' not in blk:
            probs.append('Restore-Defaults.ps1: the guarded branch does not catch its errors')
    # Check-DomainOS.ps1 may WARN about the leftovers, never FAIL
    for n, line in enumerate(rd('Check-DomainOS.ps1').split('\n'), 1):
        if 'longdpc' in line.lower() and "'FAIL'" in line:
            probs.append(f'Check-DomainOS.ps1:{n}: FAIL on a long DPC leftover (only WARN or nothing)')
    chk = rd('Check-DomainOS.ps1')
    if not re.search(r"@\('LongDpcRuntimeThreshold', 50\), @\('LongDpcQueueThreshold', 2\)[\s\S]{0,300}Add-Result 'WARN'", chk):
        probs.append('Check-DomainOS.ps1: no WARN for long DPC leftovers 50 / 2')
    R.check(C, '2.5.6: long DPC thresholds set by no task, not in expected.json / setup-plan.json; leftovers 50 / 2 on the legacy list '
               '(Undo allow-list), removed on install only while they hold our values, Check only WARNs', probs)

    rd = lambda n: open(os.path.join(pb.exe, n), encoding='utf-8-sig').read()
    pp, un = rd('Set-PowerPlan.ps1'), rd('Undo-DomainOS.ps1')
    code = '\n'.join(l for l in pp.split('\n') if not l.lstrip().startswith('#'))
    probs = []
    m = re.search(r'\$settings = @\(([\s\S]*?)\n\s*\)\n', code)
    rows = re.findall(r"@\('([0-9a-f-]{36})', '([0-9a-f-]{36})', (\d+), '[^']*'\)", m.group(1)) if m else []
    if len(rows) != 4:
        probs.append(f'Set-PowerPlan.ps1: {len(rows)} settings in $settings, expected 4 (the 2.5.4 idle thresholds were removed in 2.5.5)')
    if not re.search(r'setacvalueindex \$Plan \$\(\$s\[0\]\) \$\(\$s\[1\]\) \$\(\$s\[2\]\)', code):
        probs.append('Set-PowerPlan.ps1: the $settings loop no longer writes AC values with /setacvalueindex')
    if 'setdcvalueindex' in code.lower():
        probs.append('Set-PowerPlan.ps1 contains setdcvalueindex: DC values stay as in Balanced')
    # Undo / update: the plan is rebuilt from Balanced on every install and deleted on -Restore, so a 2.5.4 plan with
    # idle thresholds 100 / 100 gets Balanced's values back on the next install, and Undo needs no own code for them
    if '/duplicatescheme $Balanced $Plan' not in code or '/delete $Plan' not in code:
        probs.append('Set-PowerPlan.ps1: the plan is no longer rebuilt from Balanced / deleted on -Restore')
    if not re.search(r"Join-Path \$PSScriptRoot 'Set-PowerPlan\.ps1'[\s\S]{0,400}Invoke-Restore \$planScript", un):
        probs.append('Undo-DomainOS.ps1 no longer runs Set-PowerPlan.ps1 -Restore')
    # 2.5.5 (owner 2026-12-11): no idle promote / demote / idle disable anywhere in what the playbook runs or checks
    # as its own state. Check-DomainOS.ps1 may only read IDLEDISABLE of the active plan (third-party leftovers).
    for root, _, files in os.walk(pb.root):
        for fn in files:
            if not fn.lower().endswith(('.ps1', '.psm1', '.yml', '.yaml', '.cmd', '.bat', '.reg', '.json', '.conf', '.xml')):
                continue
            fp = os.path.join(root, fn)
            try:
                txt = open(fp, encoding='utf-8-sig').read()
            except (UnicodeDecodeError, OSError):
                continue
            for n, line in enumerate(txt.split('\n'), 1):
                low = line.lower()
                for tok in list(IDLE_VALUES) + ['idlepromote', 'idledemote']:
                    if tok in low:
                        probs.append(f'{os.path.relpath(fp, pb.root)}:{n}: {IDLE_VALUES.get(tok, tok.upper())} is referenced (removed in 2.5.5)')
                for tok in (IDLE_DISABLE, 'idledisable'):
                    if tok in low and fn != 'Check-DomainOS.ps1':
                        probs.append(f'{os.path.relpath(fp, pb.root)}:{n}: IDLEDISABLE is referenced (the playbook never sets it)')
    idl = [l for l in rd('Check-DomainOS.ps1').split('\n') if 'idledisable' in l.lower()]
    if len(idl) != 1 or "@('IDLEDISABLE'" not in idl[0]:
        probs.append(f'Check-DomainOS.ps1: {len(idl)} lines name IDLEDISABLE, expected only the read-only leftover check')
    R.check(C, '2.5.5: IDLEPROMOTE / IDLEDEMOTE / IDLEDISABLE not set by the playbook; Domain OS plan = Balanced + 4 AC settings, rebuilt on install, deleted by Undo', probs)


# 2.5.6 (client install of 2.5.0 on 26300.10251): WSearch was stopped, started again by a trigger before it was
# disabled, and Check-DomainOS -AfterInstall failed "service WSearch running", which halted AME. Every service that a
# task file both disables and stops is disabled FIRST; Check reports a running service whose Start is already 4 as a
# WARN ("disabled, stops after the restart") and keeps FAIL only when the Start value is wrong.
def _C_service_disable_first_256(R, ctx):
    pb = ctx.pb
    probs, pairs = [], []
    by = {}
    for a in pb.actions():
        if a.tag != '!service':
            continue
        key = (a.file, str(a.get('name')).lower(), str(a.get('option', '')))
        by.setdefault(key, []).append(a)
    for (f, name, opt), acts in by.items():
        stops = [a for a in acts if str(a.get('operation')).lower() == 'stop']
        dis = [a for a in acts if str(a.get('operation')).lower() == 'change' and str(a.get('startup')) == '4']
        if stops and dis:
            pairs.append(name)
            if min(a.line for a in dis) > min(a.line for a in stops):
                probs.append(f'{stops[0].where()}: {name} is stopped before it is disabled (startup 4 must come first)')
    for need in ('wsearch', 'diagtrack', 'dmwappushservice'):
        if need not in pairs:
            probs.append(f'{need}: no disable + stop pair found in the task files')
    R.check(C, f'2.5.6: every service that is disabled and stopped is disabled first ({", ".join(sorted(pairs))})', probs)

    src = open(os.path.join(pb.exe, 'Check-DomainOS.ps1'), encoding='utf-8-sig').read()
    probs = []
    i = src.find("elseif ($s.Stopped -and $status -eq 'Running') {")
    blk = src[i:src.find('} elseif (-not $s.Stopped', i)] if i >= 0 else ''
    code = '\n'.join(l for l in blk.split('\n') if not l.lstrip().startswith('#'))
    if not code:
        probs.append('Check-DomainOS.ps1: the "service running" branch is missing')
    else:
        if not re.search(r"\$st = 'WARN'", code):
            probs.append('a running service is not a WARN by default')
        if not re.search(r"if \(\$s\.Startup -eq 4\) \{\s*\$r = Read-RegValue \$hklm \$key 'Start'", code):
            probs.append('the branch does not read the Start value when the expected start type is 4')
        if not re.search(r"if \(\$r\.Exists -and \[int64\]\$r\.Data -eq 4\) \{ \$adv = 'disabled, stops after the restart' \} else \{ \$st = 'FAIL' \}", code):
            probs.append('Start = 4 must give WARN "disabled, stops after the restart", any other Start value FAIL')
        if code.count("'FAIL'") != 1:
            probs.append(f"the branch names FAIL {code.count(chr(39) + 'FAIL' + chr(39))} times, expected once (wrong Start value only)")
        if not re.search(r"Add-Result \$st \$area \"\$what running\" 'stopped' \$status \(Get-Source \$s\.StopItem\) \$adv", code):
            probs.append('the result line does not pass the advice')
    # the start type line itself stays FAIL on a wrong value
    if not re.search(r"else \{ Add-Result 'FAIL' \$area \"\$what start type\"", src):
        probs.append('Check-DomainOS.ps1: a wrong start type is no longer a FAIL')
    R.check(C, '2.5.6: Check: running + Start 4 = WARN "disabled, stops after the restart"; wrong Start = FAIL', probs)


# 2.5.7 (owner 2026-12-11, DomainOps/docs/ida/CUT-candidates-2026-12-11.txt, items A4 A7 A8 B1 B4 B7 B8 V1 V3 V6 V7 V9):
# cleanup values applied always, Quick Assist removed always, five hardware options OFF by default.
CLEAN_ALWAYS = [  # (file, path, value, data, type, check)
    ('updates.yml', 'HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\DeliveryOptimization', 'DODownloadMode', '0', 'REG_DWORD', 'fail'),
    ('privacy.yml', 'HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\Explorer', 'AllowOnlineTips', '0', 'REG_DWORD', 'fail'),
    ('privacy.yml', 'HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Advanced', 'Start_AccountNotifications', '0', 'REG_DWORD', 'warn'),
    ('privacy.yml', 'HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Advanced', 'ShowSyncProviderNotifications', '0', 'REG_DWORD', 'warn'),
    ('privacy.yml', 'HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\Windows Search', 'EnableDynamicContentInWSB', '0', 'REG_DWORD', 'fail'),
    ('privacy.yml', 'HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge', 'HideFirstRunExperience', '1', 'REG_DWORD', 'fail'),
    ('privacy.yml', 'HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge', 'EdgeShoppingAssistantEnabled', '0', 'REG_DWORD', 'fail'),
    ('privacy.yml', 'HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge', 'ShowRecommendationsEnabled', '0', 'REG_DWORD', 'fail'),
    ('privacy.yml', 'HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge', 'HubsSidebarEnabled', '0', 'REG_DWORD', 'fail'),
    ('privacy.yml', 'HKLM\\SOFTWARE\\Policies\\Microsoft\\EdgeUpdate', 'CreateDesktopShortcutDefault', '0', 'REG_DWORD', 'fail'),
    ('privacy.yml', 'HKLM\\SYSTEM\\CurrentControlSet\\Control\\WMI\\Autologger\\Diagtrack-Listener', 'Start', '0', 'REG_DWORD', 'warn'),
    ('privacy.yml', 'HKLM\\SOFTWARE\\Policies\\Microsoft\\FindMyDevice', 'AllowFindMyDevice', '0', 'REG_DWORD', 'fail'),
    ('privacy.yml', 'HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\Explorer', 'SettingsPageVisibility', 'hide:home', 'REG_SZ', 'fail'),
]
CLEAN_OPTIONS = {  # option -> (services disabled under it, per-user templates among them, services stopped after the disable)
    'svc-no-printer': (['Spooler', 'PrintNotify', 'PrintWorkflowUserSvc'], ['PrintWorkflowUserSvc'], ['Spooler']),
    'svc-no-sharing': (['LanmanServer'], [], ['LanmanServer']),
    'svc-no-sensors': (['WalletService', 'SensorService', 'SensrSvc', 'SensorDataService', 'SCardSvr', 'ScDeviceEnum', 'MapsBroker',
                        'WbioSrvc', 'lfsvc', 'BcastDVRUserService'], ['BcastDVRUserService'], []),
    'cap-no-face': ([], [], []),
    'cap-no-fax': (['Fax'], [], []),
}
CLEAN_CAPS = {'cap-no-face': 'Face', 'cap-no-fax': 'FaxScan'}
# never part of a cleanup (owner rules): Defender, Update, VSS, SysMain, audio, Xbox sign-in, the client side of SMB
CLEAN_NEVER = {'windefend', 'wuauserv', 'usosvc', 'bits', 'vss', 'swprv', 'sysmain', 'audiosrv', 'audioendpointbuilder',
               'xblauthmanager', 'xboxnetapisvc', 'gamingservices', 'lanmanworkstation', 'mpssvc'}


def _C_cleanup_257(R, ctx, allow, d):
    pb = ctx.pb
    rd = lambda n: open(os.path.join(pb.exe, n), encoding='utf-8-sig').read()
    acts = [a for a in pb.actions() if a.file.replace('\\', '/').startswith('Configuration/Tasks/')]
    exp = json.load(open(os.path.join(pb.exe, 'expected.json'), encoding='utf-8-sig'))
    eitems = exp.get('items') or []

    # 1. always-on values: present once, no option, the right data/type, errorAction Log, recorded + allowed, in expected.json
    probs = []
    for f, path, val, data, typ, chk in CLEAN_ALWAYS:
        hits = [a for a in acts if a.tag == '!registryValue' and str(a.get('path')) == path and str(a.get('value')) == val]
        if len(hits) != 1:
            probs.append(f'{path}\\{val}: {len(hits)} actions (expected 1)')
            continue
        a = hits[0]
        if not a.file.endswith('/' + f):
            probs.append(f'{a.where()}: {val} is expected in {f}')
        if a.get('option') or a.get('options'):
            probs.append(f'{a.where()}: {val} must be applied always (has option {a.get("option")})')
        if str(a.get('data')) != data or str(a.get('type')) != typ:
            probs.append(f'{a.where()}: {val} = {a.get("type")} {a.get("data")}, expected {typ} {data}')
        if str(a.get('errorAction')) != 'Log':
            probs.append(f'{a.where()}: {val} errorAction {a.get("errorAction")} (Log: a refused key never stops the install)')
        if f'R|{path}|{val}' not in allow:
            probs.append(f'{val}: not on the Undo allow-list')
        e = [i for i in eitems if i.get('kind') == 'registryValue' and i.get('path') == path and i.get('value') == val]
        if len(e) != 1 or e[0].get('option') or e[0].get('check') != chk:
            probs.append(f'{val}: expected.json has {len(e)} item(s); option {e[0].get("option") if e else None!r}, check '
                         f'{e[0].get("check") if e else None} (expected always, check {chk})')
    # A7: the HKCU values go where the other per-user values are written (AME: every account + Default profile)
    hkcu_files = {a.file for a in acts if a.tag == '!registryValue' and str(a.get('path')).startswith('HKCU\\') and 'Explorer\\Advanced' in str(a.get('path'))}
    if not hkcu_files:
        probs.append('no HKCU Explorer\\Advanced values found')
    R.check(C, '2.5.7: cleanup values always applied (DO HTTP only, ads in Settings/Start/Explorer/search, Edge extras, '
               'Diagtrack-Listener, Find my device, Settings home hidden): data, errorAction Log, Undo allow-list, Check '
               '(warn for HKCU and the autologger)', probs)

    # 2. Quick Assist: removed always, deprovisioned, Undo deletes the mark and lists the app
    probs = []
    ap = [a for a in acts if a.tag == '!appx' and str(a.get('name')) == 'MicrosoftCorporationII.QuickAssist*']
    if len(ap) != 1 or ap[0].get('option') or str(ap[0].get('type')) != 'family':
        probs.append(f'Quick Assist: {len(ap)} !appx actions, expected one, type family, no option')
    key = 'HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Appx\\AppxAllUserStore\\Deprovisioned\\MicrosoftCorporationII.QuickAssist_8wekyb3d8bbwe'
    dk = [a for a in acts if a.tag == '!registryKey' and str(a.get('path')) == key]
    if len(dk) != 1 or str(dk[0].get('operation')) != 'add' or dk[0].get('option') or str(dk[0].get('errorAction')) != 'Log':
        probs.append('Quick Assist: the Deprovisioned key must be added always, errorAction Log')
    un = rd('Undo-DomainOS.ps1')
    if "'MicrosoftCorporationII.QuickAssist_8wekyb3d8bbwe'" not in un:
        probs.append('Undo-DomainOS.ps1 $ours does not delete the Quick Assist Deprovisioned key')
    if not [i for i in eitems if i.get('kind') == 'appx' and i.get('name') == 'MicrosoftCorporationII.QuickAssist*' and not i.get('option')]:
        probs.append('expected.json: Quick Assist removal not checked')
    for rm in ('README.md', 'README.ru.md'):
        txt = open(os.path.join(ctx.repo, rm), encoding='utf-8').read()
        if 'Quick Assist' not in txt or 'Store' not in txt[txt.find('Quick Assist'):txt.find('Quick Assist') + 400]:
            probs.append(f'{rm}: Quick Assist and "install it again from the Store" are not described together')
    R.check(C, '2.5.7: Quick Assist removed always (all users + provisioned), deprovisioned, Undo lists it for the Store', probs)

    # 3. the five options: offered, OFF by default, on two pages right after the services page, recorded
    probs = []
    names = [p['options'] for p in pb.conf.pages]
    flat = {o['name']: (i, o) for i, opts in enumerate(names) for o in opts}
    svc_page = flat.get('svc-search', (None,))[0]
    for o in CLEAN_OPTIONS:
        if o not in flat:
            probs.append(f'playbook.conf: option {o} is missing')
            continue
        i, oo = flat[o]
        if oo['checked']:
            probs.append(f'playbook.conf: option {o} must be IsChecked="false"')
        if svc_page is None or i not in (svc_page + 1, svc_page + 2):
            probs.append(f'playbook.conf: option {o} is on page {i + 1}, expected right after the services page ({svc_page and svc_page + 1})')
    conf = pb.conf.text
    for o, words in (('svc-no-printer', ['Print to PDF']), ('svc-no-sharing', ['LanmanWorkstation', '445']),
                     ('svc-no-sensors', ['fingerprint', 'smart card', 'time zone', 'rotation', 'brightness']),
                     ('cap-no-face', ['infrared']), ('cap-no-fax', ['scanners'])):
        blk = conf[conf.find(o + ':'):conf.find(o + ':') + 700] if (o + ':') in conf else ''
        for w in words:
            if w.lower() not in blk.lower():
                probs.append(f'playbook.conf: the description of {o} does not say "{w}"')
    R.check(C, '2.5.7: five hardware options, OFF by default, on the two pages after the services page, with EN descriptions of what stops working', probs)

    # 4. services: exactly the listed ones under each option, Start 4 via change, errorAction Ignore, disable before stop,
    #    templates not stopped and marked [check: warn], allow-list, Restore-Defaults map, legacy list free of them
    probs = []
    opt_svc = {}
    for a in acts:
        if a.tag == '!service' and str(a.get('option', '')) in CLEAN_OPTIONS:
            opt_svc.setdefault(str(a.get('option')), []).append(a)
    for o, (svcs, templates, stopped) in CLEAN_OPTIONS.items():
        got = opt_svc.get(o, [])
        changed = [str(a.get('name')) for a in got if str(a.get('operation')) == 'change']
        if sorted(changed) != sorted(svcs):
            probs.append(f'{o}: services disabled {sorted(changed)}, expected {sorted(svcs)}')
        for a in got:
            n = str(a.get('name'))
            if n.lower() in CLEAN_NEVER:
                probs.append(f'{a.where()}: {n} must never be touched')
            if str(a.get('errorAction')) != 'Ignore':
                probs.append(f'{a.where()}: {n} errorAction {a.get("errorAction")} (Ignore: a service this build lacks is skipped)')
            if str(a.get('operation')) == 'change' and str(a.get('startup')) != '4':
                probs.append(f'{a.where()}: {n} startup {a.get("startup")}, expected 4')
            if str(a.get('operation')) not in ('change', 'stop'):
                probs.append(f'{a.where()}: {n} operation {a.get("operation")} (only change / stop)')
            if f'S|{n}' not in allow:
                probs.append(f'{n}: not on the Undo allow-list')
        stops = [a for a in got if str(a.get('operation')) == 'stop']
        if sorted(str(a.get('name')) for a in stops) != sorted(stopped):
            probs.append(f'{o}: stopped {sorted(str(a.get("name")) for a in stops)}, expected {sorted(stopped)}')
        for s in stops:
            ch = [a for a in got if str(a.get('name')) == str(s.get('name')) and str(a.get('operation')) == 'change']
            if not ch or ch[0].line > s.line:
                probs.append(f'{s.where()}: {s.get("name")} is stopped before it is disabled')
        for tname in templates:
            e = [i for i in eitems if i.get('kind') == 'service' and i.get('name') == tname]
            if not e or any(i.get('check') != 'warn' for i in e):
                probs.append(f'{tname}: per-user template must be [check: warn] in expected.json')
            if any(str(a.get('name')) == tname and str(a.get('operation')) == 'stop' for a in got):
                probs.append(f'{tname}: a per-user template cannot be stopped')
        for n in svcs:
            e = [i for i in eitems if i.get('kind') == 'service' and i.get('name') == n and i.get('operation') == 'change']
            if len(e) != 1 or e[0].get('option') != o or e[0].get('startup') != 4:
                probs.append(f'expected.json: {n} start type 4 under {o} not checked')
    lsvc = {x.lower() for x in (d.get('legacyServices') or [])}
    omap = d.get('optionServices') or {}
    want = {n: o for o, (svcs, _, _) in CLEAN_OPTIONS.items() for n in svcs}
    if omap != want:
        probs.append(f'$DomainOSOptionServices {omap} differs from the services of the options {want}')
    for n in want:
        if n.lower() in lsvc:
            probs.append(f'{n}: still on $DomainOSLegacyServices (Restore-Defaults would put it back although the option is ticked)')
    rdf = '\n'.join(l for l in rd('Restore-Defaults.ps1').split('\n') if not l.lstrip().startswith('#'))
    if not re.search(r"Get-Item -LiteralPath 'HKLM:\\SOFTWARE\\Domain OS\\Options'", rdf) or \
       not re.search(r'foreach \(\$name in @\(\$DomainOSOptionServices\.Keys\)\) \{\s*if \(\$ticked -contains \$DomainOSOptionServices\[\$name\]\) \{ continue \}', rdf):
        probs.append('Restore-Defaults.ps1: does not skip the option services whose option is ticked')
    # options.yml runs before Restore-Defaults (it reads the record)
    main = [a for a in pb.docs[os.path.join('Configuration', 'main.yml')]['actions']]
    io = next((k for k, a in enumerate(main) if a.tag == '!task' and 'options.yml' in str(a.get('path'))), None)
    ir = next((k for k, a in enumerate(main) if a.tag == '!run' and 'Restore-Defaults.ps1' in str(a.get('args'))), None)
    if io is None or ir is None or io > ir:
        probs.append('main.yml: Tasks\\options.yml must run before Restore-Defaults.ps1')
    R.check(C, '2.5.7: option services: Start 4, errorAction Ignore, Spooler / LanmanServer disabled before stopped, templates '
               'WARN-only and not stopped, none protected, allow-list, Restore-Defaults gives them back when unticked', probs)

    # 5. capabilities: Set-Capabilities.ps1 under the right option, Log on failure, restored by Undo before the services,
    #    copied with the tools, checked (WARN only) by Check
    probs = []
    for o, grp in CLEAN_CAPS.items():
        runs = [a for a in acts if a.tag == '!run' and 'Set-Capabilities.ps1' in str(a.get('args')) and str(a.get('option')) == o]
        if len(runs) != 1:
            probs.append(f'{o}: {len(runs)} Set-Capabilities.ps1 runs (expected 1)')
            continue
        a = runs[0]
        if f'-Group {grp}' not in str(a.get('args')):
            probs.append(f'{a.where()}: -Group {grp} expected')
        h = {str(k): str(v) for k, v in (a.get('handleExitCodes') or {}).items()}
        if h != {'!0': 'Log'}:
            probs.append(f'{a.where()}: handleExitCodes {h} (a missing or stuck component must never stop the install: {{"!0": Log}})')
        if a.get('runas'):
            probs.append(f'{a.where()}: runs as {a.get("runas")} (TrustedInstaller expected, like the other system scripts)')
    fax_dis = [a for a in acts if a.tag == '!service' and str(a.get('name')) == 'Fax']
    fax_run = [a for a in acts if a.tag == '!run' and '-Group FaxScan' in str(a.get('args'))]
    if not fax_dis or not fax_run or fax_dis[0].file != fax_run[0].file or fax_dis[0].line > fax_run[0].line:
        probs.append('the Fax service must be disabled before Print.Fax.Scan is removed (same file, earlier line)')
    sc = rd('Set-Capabilities.ps1')
    for need in ("'Face' = @('Hello.Face.*')", "'FaxScan' = @('Print.Fax.Scan~*')", 'Remove-WindowsCapability -Online', 'Add-WindowsCapability -Online',
                 "Undo\\capabilities.json", 'Test-DomainOSFile $saved', 'exit 2', 'Optional features'):
        if need not in sc:
            probs.append(f'Set-Capabilities.ps1 does not contain {need}')
    if sc.find('WriteAllText($saved') < 0 or sc.find('WriteAllText($saved') > sc.find('Remove-WindowsCapability -Online -Name'):
        probs.append('Set-Capabilities.ps1: the list is not saved before the first removal')
    if 'Set-Capabilities.ps1' not in rd('Install-DomainOS.ps1'):
        probs.append('Install-DomainOS.ps1 does not copy Set-Capabilities.ps1 to the tools (Undo runs it from there)')
    un = rd('Undo-DomainOS.ps1')
    i_cap, i_svc = un.find('-File $capScript -Restore'), un.find('# ---- services: the start-up type they had')
    if i_cap < 0 or i_svc < 0 or i_cap > i_svc:
        probs.append('Undo-DomainOS.ps1: the capabilities must be installed again BEFORE the services get their start types')
    blk = un[i_cap:i_cap + 1200]
    if not re.search(r"2 \{ \$capLeft = \$true; Write-Log '[^']*Optional features", blk) or '$failed++' in blk.split('default')[0]:
        probs.append('Undo-DomainOS.ps1: exit 2 (not installable without Windows Update) must be listed for Settings, not counted as failed')
    chk = rd('Check-DomainOS.ps1')
    m = re.search(r"\$capGroups = @\(([^\n]*)\)\n", chk)
    if not m or "'cap-no-face', 'Face', 'Hello.Face.*'" not in m.group(1) or "'cap-no-fax', 'FaxScan', 'Print.Fax.Scan~*'" not in m.group(1):
        probs.append('Check-DomainOS.ps1: no capability check for cap-no-face / cap-no-fax')
    cb = chk[chk.find('$capGroups'):chk.find("if ($script:Selected.Contains('install-scheduler'))")]
    if "'FAIL'" in cb or 'Invoke-WithTimeout' not in cb:
        probs.append('Check-DomainOS.ps1: the capability check must only WARN and read with a time limit')
    for rm in ('README.md', 'README.ru.md'):
        txt = open(os.path.join(ctx.repo, rm), encoding='utf-8').read()
        if 'Optional features' not in txt and 'Дополнительные компоненты' not in txt:
            probs.append(f'{rm}: does not say that removed components come back from Settings > Optional features')
    R.check(C, '2.5.7: Hello face / Fax and Scan removed by Set-Capabilities.ps1 (saved first, Log on failure), put back by Undo '
               '(Windows Update, else Settings > Optional features), checked as WARN', probs)

    # 6. Check: a service start type marked [check: warn] is a WARN; version 2.5.7 everywhere
    probs = []
    if not re.search(r"elseif \(\$s\.StartupItem\.check -eq 'warn'\) \{ Add-Result 'WARN' \$area \"\$what start type\"", chk):
        probs.append('Check-DomainOS.ps1: a service start type marked [check: warn] is not a WARN')
    if exp.get('version') != pb.conf.version:
        probs.append('expected.json version differs')
    wn = rd(os.path.join('Guide', 'whats-new.html'))
    m = re.search(r'\{ v: "(2\.5\.7)"', wn)   # the 2.5.7 entry (newer versions add theirs above it)
    if not m:
        probs.append('whats-new.html: no 2.5.7 entry')
    else:
        top = wn[m.start():wn.find('{ v: "', m.end())]
        for w in ('Quick Assist', 'Delivery Optimization', 'Edge', 'printer', 'face', 'Fax', 'off by default', 'по умолчанию выключены'):
            if w.lower() not in top.lower():
                probs.append(f'whats-new.html 2.5.7: does not mention "{w}"')
    for rm in ('README.md', 'README.ru.md'):
        txt = open(os.path.join(ctx.repo, rm), encoding='utf-8').read()
        if f'Domain-OS-{pb.conf.version}.apbx' not in txt:
            probs.append(f'{rm}: not on version {pb.conf.version}')
        for o in CLEAN_OPTIONS:
            if o not in txt:
                probs.append(f'{rm}: option {o} is not described')
    R.check(C, '2.5.7: Check WARNs on a [check: warn] start type; version, What\'s new EN/RU and READMEs describe the cleanup', probs)


CLEANUP_TASK = 'Domain OS cleanup after Undo'


def _C_full_removal(R, ctx):
    """2.5.3: Undo removes everything Domain OS added (owner 2026-12-10), safely; the lock screen goes back to Spotlight."""
    pb = ctx.pb
    rd = lambda n: open(os.path.join(pb.exe, n), encoding='utf-8-sig').read()
    un, wp, inst, chk = rd('Undo-DomainOS.ps1'), rd('Set-Wallpapers.ps1'), rd('Install-DomainOS.ps1'), rd('Check-DomainOS.ps1')
    code = '\n'.join(l for l in un.split('\n') if not l.lstrip().startswith('#'))
    body = code[code.index('param('):]
    probs = []
    # -RemoveTools: still accepted, used nowhere (the removal is the default)
    if not re.search(r'param\(\[switch\]\$RemoveTools\)', body):
        probs.append('Undo-DomainOS.ps1 no longer accepts -RemoveTools (old Start menu shortcuts pass it)')
    if len(re.findall(r'\$RemoveTools\b', body)) != 1:
        probs.append('Undo-DomainOS.ps1 still makes something depend on -RemoveTools: the full removal must be the default')
    for need, why in [
        ("'--uninstall'", 'the Toolbox full reset'),
        ("Unregister-ScheduledTask -TaskName 'DomainScheduler'", 'the Toolbox autostart task'),
        ("'Domain OS Toolbox.lnk'", 'the Toolbox desktop shortcut'),
        ("'Domain OS Setup check'", 'the Setup after-restart task'),
        ("Remove-DomainOSNet", 'Domain Net (closed, driver unloaded, removed)'),
        ("'Web\\Wallpaper\\Domain OS'", 'the wallpapers folder'),
        ("Start Menu\\Programs\\Domain OS'", 'the Start menu folder'),
        ("'HKLM:\\SOFTWARE\\Domain OS'", 'Domain OS\' own registry key'),
        ("DeleteFolder('Domain OS'", 'the \\Domain OS\\ task folder'),
        ("'Domain OS Toolbox')", 'ProgramData\\Domain OS Toolbox'),
        ("(Join-Path $env:ProgramFiles 'Domain OS')", 'Program Files\\Domain OS'),
        ("'Domain OS undo log.txt'", 'the log on the desktop'),
        (f"'{CLEANUP_TASK}'", 'the one-shot cleanup task'),
        ("-UserId 'S-1-5-18'", 'the cleanup task runs as SYSTEM'),
        ('New-ScheduledTaskTrigger -AtStartup', 'what is in use goes at the next start'),
        ('rd /s /q', 'rd /s does not follow links'),
        ("ReparsePoint", 'a linked folder is never followed'),
        ("'Undo\\state.json'", 'the cleanup stops when a new install saved a fresh state'),
    ]:
        if need not in body:
            probs.append(f'Undo-DomainOS.ps1 does not contain {need} ({why})')
    # the folders, the Start menu folder and the cleanup task only after a COMPLETE undo, and the log is saved first
    m = re.search(r"if \(\$failed -eq 0 -and \$PSCmdlet\.ShouldProcess\('Domain OS', '([^']*)'\)\)", body)
    if not m or 'Start Menu' not in body[m.start():m.start() + 1500]:
        probs.append('Undo-DomainOS.ps1: the Start menu folder / tasks / registry key are not removed under "$failed -eq 0"')
    tail = body[body.index("if (-not $WhatIfPreference) {\n    if ($failed -eq 0)"):] if "if (-not $WhatIfPreference) {\n    if ($failed -eq 0)" in body else ''
    if not tail:
        probs.append('Undo-DomainOS.ps1: the end block (if -not WhatIf / if failed -eq 0) was not found')
    else:
        i_copy, i_reg = tail.find("'Domain OS undo log.txt'"), tail.find('Register-DomainOSCleanup')
        if i_copy < 0 or i_reg < 0 or i_copy > i_reg:
            probs.append('Undo-DomainOS.ps1: the log must be copied to the desktop BEFORE the folders are scheduled for deletion')
        if not re.search(r'if \(\$failed -eq 0\) \{\s*if \(-not \$deskLog\)[^\n]*\n\s*else \{\s*try \{ Register-DomainOSCleanup', tail):
            probs.append('Undo-DomainOS.ps1: Register-DomainOSCleanup must run only when Failed is 0 and the log was saved')
    if 'Unregister-ScheduledTask -TaskName ' + "'" + CLEANUP_TASK + "'" not in inst:
        probs.append('Install-DomainOS.ps1 -Part Tools does not cancel a pending cleanup after Undo (a new install before the restart)')
    if CLEANUP_TASK not in chk:
        probs.append('Check-DomainOS.ps1 does not know the cleanup task (a removed Domain OS would look broken)')
    R.check(C, 'Undo removes everything Domain OS added: Toolbox reset first, tasks, shortcuts, Domain Net, wallpapers, '
               'Start menu, registry key, folders via a one-shot SYSTEM task only after a complete undo, log on the desktop', probs)
    # lock screen: Spotlight back, decided by the main saved state, not by the copy Set-Wallpapers saved after apps.yml
    probs = []
    r = wp[wp.index('if ($Restore) {'):wp.index('# ======================================== Install')]
    if "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\ContentDeliveryManager" not in r or "Undo\\$f" not in r:
        probs.append('Set-Wallpapers.ps1 -Restore does not read the Spotlight values from the main saved state (Undo\\state.json)')
    if '$s.cdm' in r:
        probs.append('Set-Wallpapers.ps1 -Restore still writes the Spotlight values it saved itself (they are 0 after apps.yml)')
    if not re.search(r'if \(-not \$spotlight -and \(Test-DomainOSFile \$lockCopy\)\) \{ Set-LockImage \$lockCopy', r):
        probs.append('Set-Wallpapers.ps1 -Restore sets the saved lock screen picture even when Spotlight was on (it would switch the lock screen to "Picture")')
    if "Web\\Screen\\img100.jpg" not in r:
        probs.append("Set-Wallpapers.ps1 -Restore does not put Windows' default lock screen picture back before Spotlight")
    if re.search(r'New-Item -Path \$cdm -Force', wp.replace('if (-not (Test-Path -LiteralPath $cdm)) { New-Item -Path $cdm -Force', '')):
        probs.append('Set-Wallpapers.ps1 uses New-Item -Force on the existing ContentDeliveryManager key (it recreates the key empty)')
    R.check(C, 'Undo gives the lock screen back to Windows Spotlight (the Windows default) unless it was off before Domain OS', probs)
    # the CI round trip checks it on a real Windows
    rt = open(os.path.join(ctx.tests, 'ci', 'RoundTrip.ps1'), encoding='utf-8-sig').read()
    probs = [f'tests/ci/RoundTrip.ps1 does not check {w}' for n, w in [
        ("'Domain OS undo log.txt'", 'the log on the desktop'), (CLEANUP_TASK, 'the cleanup task'),
        ("'Domain OS Toolbox'", 'ProgramData\\Domain OS Toolbox'), ('Windows Spotlight is back', 'the lock screen'),
        ('RotatingLockScreenEnabled', 'the Spotlight values'), ("'HKLM\\SOFTWARE\\Domain OS'", 'the registry key')] if n not in rt]
    R.check(C, 'the Windows CI round trip verifies the removal (folders gone or scheduled) and the lock screen values', probs)
    # Domain Net: postponed and taken out in 2.5.3 (owner 2026-12-10); an update removes an installed one
    probs = []
    common = rd('DomainOS-Common.ps1')
    build = open(os.path.join(ctx.repo, 'build.sh'), encoding='utf-8').read()
    if re.search(r'cp [^\n]*DomainNet', build) or 'mkdir -p playbook/Executables/DomainNet' in build:
        probs.append('build.sh still copies Domain Net into the playbook')
    if os.path.isdir(os.path.join(pb.exe, 'DomainNet')):
        probs.append('playbook/Executables/DomainNet exists: it would be packed into the apbx')
    if "New-Shortcut 'Domain Net'" in inst or "Join-Path $here 'DomainNet'" in inst:
        probs.append('Install-DomainOS.ps1 still installs Domain Net')
    tools = inst[inst.index("'Tools' {"):inst.index("'Scheduler' {")]
    if not re.search(r'try \{ \[void\]\(Remove-DomainOSNet', tools):
        probs.append('Install-DomainOS.ps1 -Part Tools (runs on every install/update) does not remove Domain Net inside a try (it must never stop the install)')
    m = re.search(r'function Remove-DomainOSNet\b[\s\S]*?\n\}', common)
    fn = m.group(0) if m else ''
    for need, why in [("'domain-net.exe'", 'domain-net stop unloads the driver'), ("'stop'", 'domain-net stop'),
                      ("IndexOf($netDir + '\\'", 'only driver services from Domain Net\'s own folder are deleted'),
                      ("-TaskName 'Domain Net'", 'its task'), ("Domain Net.lnk'", 'its Start menu shortcut'),
                      ("'Domain OS\\Net'", 'its folders'), ('MoveFileEx', 'delete-on-reboot for a locked file'),
                      ("$ErrorActionPreference = 'Continue'", 'sc.exe stderr must not stop it'), ('return 0', 'nothing to do when it is not there')]:
        if need not in fn:
            probs.append(f'DomainOS-Common.ps1 Remove-DomainOSNet does not contain {need} ({why})')
    if 'Domain Net left over' not in chk:
        probs.append('Check-DomainOS.ps1 does not warn about Domain Net leftovers')
    R.check(C, 'Domain Net is no longer shipped; an install/update and Undo remove an installed one (never failing the install)', probs)
    # READMEs describe it
    probs = []
    for f in ('README.md', 'README.ru.md'):
        txt = open(os.path.join(ctx.repo, f), encoding='utf-8').read()
        for need in ('Domain OS undo log.txt', CLEANUP_TASK, 'Spotlight'):
            if need not in txt:
                probs.append(f'{f}: the Undo section does not mention "{need}"')
        if 'RemoveTools' in txt and '-RemoveTools' in txt.split('Undo', 1)[-1] and 'no effect' not in txt and 'ничего не меняет' not in txt:
            probs.append(f'{f}: still tells users to use -RemoveTools')
    R.check(C, 'README.md / README.ru.md describe the full removal, the desktop log and the lock screen', probs)


# 2.5.8 (owner 2026-12-11, DomainOps/docs/mockups/system-visuals-1211): the look is one radio choice. Domain OS Dark =
# the "Datasheet" colours, Domain OS Light = the "Bench" colours, or the Windows look kept. No new dark wallpapers; the
# light set is the 14 light versions; the lock screen stays dark in both. Two .theme files to switch later, drive and
# Start folder icons, the OEM support entry only when empty. Everything saved first and put back by Undo.
THEME_OPTIONS = ('theme-dark', 'theme-light', 'theme-keep')
_P = 'HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize'
_A = 'HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Accent'
_D = 'HKCU\\Software\\Microsoft\\Windows\\DWM'
_DT = 'HKCU\\Control Panel\\Desktop'


def _theme_values(acc, light, transp, title, pal):
    abgr = 0xFF000000 | int(acc[4:6], 16) << 16 | int(acc[2:4], 16) << 8 | int(acc[0:2], 16)
    argb = 0xC4000000 | int(acc, 16)
    return {
        (_P, 'AppsUseLightTheme'): ('REG_DWORD', str(light)), (_P, 'SystemUsesLightTheme'): ('REG_DWORD', str(light)),
        (_P, 'EnableTransparency'): ('REG_DWORD', str(transp)), (_P, 'ColorPrevalence'): ('REG_DWORD', '0'),
        (_DT, 'AutoColorization'): ('REG_DWORD', '0'),
        (_A, 'AccentColorMenu'): ('REG_DWORD', str(abgr)), (_A, 'StartColorMenu'): ('REG_DWORD', str(abgr)),
        (_A, 'AccentPalette'): ('REG_BINARY', ''.join(c + '00' for c in pal)),
        (_D, 'AccentColor'): ('REG_DWORD', str(abgr)), (_D, 'ColorizationColor'): ('REG_DWORD', str(argb)),
        (_D, 'ColorPrevalence'): ('REG_DWORD', str(title)),
    }


# the mockup values (gen.py STYLES: datasheet / bench)
THEME_VALUES = {
    'theme-dark': _theme_values('686E76', 0, 1, 0, ['F5F5F7', 'A1A1AA', 'A1A1AA', '686E76', '3F3F46', '111418', '0B0B0C', '686E76']),
    'theme-light': _theme_values('111418', 1, 0, 1, ['686E76', '3F3F46', '3F3F46', '111418', '111418', '0B0B0C', '08080A', '111418']),
}


def _jpeg_size(path):
    with open(path, 'rb') as f:
        b = f.read()
    if b[:2] != b'\xff\xd8':
        return None
    i = 2
    while i < len(b) - 9:
        if b[i] != 0xFF:
            i += 1
            continue
        m = b[i + 1]
        if m in (0xC0, 0xC1, 0xC2):
            return int.from_bytes(b[i + 7:i + 9], 'big'), int.from_bytes(b[i + 5:i + 7], 'big')
        if m in (0xD8, 0x01) or 0xD0 <= m <= 0xD7:
            i += 2
            continue
        i += 2 + int.from_bytes(b[i + 2:i + 4], 'big')
    return None


def _C_appearance_258(R, ctx, allow):
    pb = ctx.pb
    rd = lambda n: open(os.path.join(pb.exe, n), encoding='utf-8-sig').read()
    acts = [a for a in pb.actions() if a.file.replace('\\', '/').startswith('Configuration/Tasks/')]
    exp = json.load(open(os.path.join(pb.exe, 'expected.json'), encoding='utf-8-sig'))
    plan = json.load(open(os.path.join(pb.exe, 'setup-plan.json'), encoding='utf-8'))

    # 1. option wiring: one radio page, Dark the default (dark mode and wallpapers were on by default), old options gone
    probs = []
    radio = [p for p in pb.conf.pages if p['kind'] == 'RadioPage']
    names = pb.conf.option_names()
    if len(radio) != 1 or [o['name'] for o in radio[0]['options']] != list(THEME_OPTIONS):
        probs.append(f'playbook.conf: expected one RadioPage with {THEME_OPTIONS}, got {[(p["kind"], [o["name"] for o in p["options"]]) for p in radio]}')
    elif radio[0]['default'] != 'theme-dark':
        probs.append(f'playbook.conf: the look defaults to {radio[0]["default"]}, expected theme-dark (the earlier default)')
    for old in ('wallpaper', 'ui-dark'):
        if old in names:
            probs.append(f'playbook.conf still offers {old} (replaced by the look in 2.5.8)')
        if any(str(a.get('option', '')).lstrip('!') == old for a in pb.actions()):
            probs.append(f'a task still uses option {old}')
    eo = {o['name']: o for o in exp.get('options', [])}
    for n in THEME_OPTIONS:
        if n not in eo or eo[n].get('kind') != 'RadioOption' or eo[n].get('default') != (n == 'theme-dark'):
            probs.append(f'expected.json option {n}: {eo.get(n)} (expected RadioOption, default {n == "theme-dark"})')
    rec = [a for a in acts if a.file.endswith('options.yml') and a.tag == '!registryValue' and str(a.get('value')) in THEME_OPTIONS]
    if sorted(str(a.get('value')) for a in rec) != sorted(THEME_OPTIONS):
        probs.append('options.yml does not record the three look options')
    pp = [p for p in plan['pages'] if p.get('radio')]
    if len(pp) != 1 or [o['name'] for o in pp[0]['options']] != list(THEME_OPTIONS) or [o['default'] for o in pp[0]['options']] != [True, False, False]:
        probs.append('setup-plan.json: the look page is not a radio page with Dark as the default (run tools/gen-setup.py)')
    else:
        was = {o['name']: o.get('was') for o in pp[0]['options']}
        if was != {'theme-dark': ['wallpaper', 'ui-dark'], 'theme-light': ['wallpaper', '!ui-dark'], 'theme-keep': ['!wallpaper']}:
            probs.append(f'setup-plan.json: the mapping from the 2.5.7 options is {was}')
    cpp = open(os.path.join(ctx.repo, 'setup', 'src', 'setup.cpp'), encoding='utf-8').read()
    for need, why in [('page["radio"].Bool(false)', 'reads radio pages'), ('other.radio == o.radio', 'a click turns the others of the group off'),
                      ('g_opts[i].was', 'maps the options of 2.5.7'), ('"WIN"', 'a section label for the page after the look')]:
        if need not in cpp:
            probs.append(f'setup/src/setup.cpp: {why} ({need} not found)')
    for n in THEME_OPTIONS:
        if f'{{"{n}", ' not in cpp:
            probs.append(f'setup/src/setup.cpp: no texts for {n}')
    for n in ('"wallpaper"', '"ui-dark"'):
        if '{' + n + ', ' in cpp:
            probs.append(f'setup/src/setup.cpp: still has texts for {n}')
    R.check(C, '2.5.8: the look is one radio choice (Dark default, Light, Keep) in playbook.conf, options.yml, expected.json, '
               'setup-plan.json (with the 2.5.7 mapping) and Domain OS Setup', probs)

    # 2. the values of each theme: exactly the mockup values, per-user, Log, Check WARN only, recorded for Undo
    probs = []
    items = [i for i in exp['items'] if i.get('kind') == 'registryValue' and i.get('option') in THEME_VALUES]
    for opt, want in THEME_VALUES.items():
        got = {}
        for a in acts:
            if a.tag == '!registryValue' and str(a.get('option')) == opt and not a.file.endswith('options.yml'):
                got[(str(a.get('path')), str(a.get('value')))] = (str(a.get('type')), str(a.get('data')))
                if str(a.get('errorAction')) != 'Log':
                    probs.append(f'{a.where()}: errorAction {a.get("errorAction")} (a colour must never stop the install)')
                if f'R|{a.get("path")}|{a.get("value")}' not in allow:
                    probs.append(f'{a.where()}: {a.get("value")} is not on the Undo allow-list')
        if got != want:
            for k in sorted(set(got) | set(want)):
                if got.get(k) != want.get(k):
                    probs.append(f'{opt}: {k[0]}\\{k[1]} = {got.get(k)}, expected {want.get(k)}')
        for i in [i for i in items if i['option'] == opt]:
            if i.get('check') != 'warn':
                probs.append(f'expected.json: {opt} {i["path"]}\\{i["value"]} check {i.get("check")} (must be warn: the user may change the theme)')
        if len([i for i in items if i['option'] == opt]) != len(want):
            probs.append(f'expected.json: {len([i for i in items if i["option"] == opt])} values for {opt}, expected {len(want)}')
    if any(str(a.get('option')) == 'theme-keep' for a in acts if a.tag in ('!registryValue', '!run') and not a.file.endswith('options.yml')):
        probs.append('theme-keep must change nothing (an action is gated by theme-keep itself)')
    for a in acts:
        if a.tag == '!registryValue' and str(a.get('path')).startswith(('HKCU\\Software\\Microsoft\\Windows\\DWM', _A)) and str(a.get('option')) not in THEME_VALUES:
            probs.append(f'{a.where()}: accent value outside the two themes')
    R.check(C, '2.5.8: Domain OS Dark = Datasheet colours, Domain OS Light = Bench colours (accent, palette, mode, '
               'transparency, title bars; Start and taskbar neutral), errorAction Log, Check WARN, on the Undo allow-list', probs)

    # 3. wallpapers: the 14 dark ones stay, the 14 light versions at 3840 x 2160; the lock screen stays dark
    probs = []
    wdir = os.path.join(pb.exe, 'Wallpaper')
    dark = sorted(f for f in os.listdir(wdir) if f.lower().endswith('.jpg'))
    light = sorted(os.listdir(os.path.join(wdir, 'Light'))) if os.path.isdir(os.path.join(wdir, 'Light')) else []
    if len(dark) != 14:
        probs.append(f'{len(dark)} dark wallpapers (expected the 14 of 2.5.7)')
    if [f.replace('-v2.jpg', '') for f in dark] != [f.replace('-light.jpg', '') for f in light]:
        probs.append(f'the light set does not match the dark one name by name: {light}')
    for f in light:
        size = _jpeg_size(os.path.join(wdir, 'Light', f))
        if size != (3840, 2160):
            probs.append(f'Wallpaper/Light/{f}: {size}, expected 3840 x 2160 JPEG')
    if any(f.lower().startswith('lock') for f in light):
        probs.append('a lock* picture in the light set (the lock screen must stay dark)')
    wp = rd('Set-Wallpapers.ps1')
    if not re.search(r"\$lock = @\(\$pics \| Where-Object \{ \$_\.BaseName -like 'lock\*' \}\)\[0\]; if \(-not \$lock\) \{ \$lock = \$pics\[0\] \}", wp) \
            or 'Set-LockImage (Join-Path $dir $lock.Name)' not in wp:
        probs.append('Set-Wallpapers.ps1: the lock screen picture is not taken from the dark set in both themes')
    if "[ValidateSet('Dark', 'Light')][string]$Look = 'Dark'" not in wp or 'Slideshow($showDir' not in wp:
        probs.append('Set-Wallpapers.ps1: -Look Dark|Light does not choose the slideshow folder')
    runs = {}
    for a in acts:
        inv = ame.ps_invocation(a) if a.tag == '!run' else None
        if inv and ntpath.basename(inv[0]) in ('Set-Wallpapers.ps1', 'Set-Appearance.ps1'):
            runs[(ntpath.basename(inv[0]), str(a.get('option')))] = a
    for key, args in ((('Set-Wallpapers.ps1', 'theme-dark'), '-Look Dark'), (('Set-Wallpapers.ps1', 'theme-light'), '-Look Light'), (('Set-Appearance.ps1', '!theme-keep'), '')):
        a = runs.get(key)
        if not a:
            probs.append(f'no !run of {key[0]} with option {key[1]}')
            continue
        if args and not str(a.get('args', '')).rstrip().endswith(args):
            probs.append(f'{a.where()}: {key[0]} for {key[1]} is not run with {args}')
        if (a.get('handleExitCodes') or {}).get('!0') != 'Log':
            probs.append(f'{a.where()}: {key[0]} must not stop the install (handleExitCodes !0: Log)')
        if a.get('runas') != 'currentUserElevated':
            probs.append(f'{a.where()}: {key[0]} must run as the installing account (currentUserElevated)')
    if len(runs) != 3:
        probs.append(f'{len(runs)} wallpaper / appearance steps, expected 3: {sorted(runs)}')
    R.check(C, '2.5.8: 14 dark + 14 light wallpapers (3840 x 2160, same names), slideshow by -Look, lock screen dark in both, '
               'the look steps never stop the install', probs)

    # 4. the .theme files: valid INI with the keys Windows needs, colours and folders of their theme
    probs = []
    if not ctx.pwsh:
        R.add(C, '2.5.8: the .theme files are valid INI with the expected keys', SKIP, 'no pwsh')
    else:
        import configparser
        script = ("$ErrorActionPreference='Stop'; . (Join-Path '" + pb.exe.replace("'", "''") + "' 'DomainOS-Common.ps1'); "
                  "foreach ($l in 'Dark','Light') { $d = Get-DomainOSWallpaperDir $l; Write-Output ('=====' + $l); "
                  "Get-DomainOSThemeText $l $d (Join-Path $d 'x.jpg') }")
        r = subprocess.run([ctx.pwsh, '-NoProfile', '-NonInteractive', '-Command', script], capture_output=True, text=True,
                           timeout=120, env=dict(ctx.env, SystemRoot='SYSROOT', ProgramData=os.path.join(ctx.tmp, 'pd258')))
        texts = dict(re.findall(r'=====(Dark|Light)\n(.*?)(?=\n=====|\Z)', r.stdout, re.S))
        if r.returncode != 0 or set(texts) != {'Dark', 'Light'}:
            probs.append(f'Get-DomainOSThemeText failed (exit {r.returncode}): {(r.stdout + r.stderr)[-400:]}')
        for look, txt in texts.items():
            cp = configparser.ConfigParser(interpolation=None, strict=True, comment_prefixes=(';',))
            cp.optionxform = str
            try:
                cp.read_string(txt)
            except Exception as ex:
                probs.append(f'{look}.theme is not valid INI: {ex}')
                continue
            opt = 'theme-' + look.lower()
            col = int(THEME_VALUES[opt][(_D, 'ColorizationColor')][1])
            # (pwsh on Linux: SystemRoot = SYSROOT, Join-Path adds '/'; on Windows C:\\Windows\\Web\\Wallpaper\\Domain OS[ Light])
            root = cp.get('Slideshow', 'ImagesRootPath', fallback='')
            if not re.fullmatch(r'SYSROOT[\\/]Web[\\/]Wallpaper[\\/]Domain OS' + (' Light' if look == 'Light' else ''), root):
                probs.append(f'{look}.theme [Slideshow] ImagesRootPath = {root!r}, expected %SystemRoot%\\Web\\Wallpaper\\Domain OS' + (' Light' if look == 'Light' else ''))
            folder = root
            want = {('Theme', 'DisplayName'): f'Domain OS {look}',
                    ('Control Panel\\Desktop', 'TileWallpaper'): '0',
                    ('Control Panel\\Desktop', 'WallpaperStyle'): '10',
                    ('Slideshow', 'Interval'): '600000', ('Slideshow', 'Shuffle'): '1',
                    ('VisualStyles', 'Path'): '%SystemRoot%\\resources\\Themes\\Aero\\Aero.msstyles', ('VisualStyles', 'ColorStyle'): 'NormalColor',
                    ('VisualStyles', 'Size'): 'NormalSize', ('VisualStyles', 'AutoColorization'): '0',
                    ('VisualStyles', 'ColorizationColor'): '0X%08X' % col,
                    ('VisualStyles', 'Transparency'): THEME_VALUES[opt][(_P, 'EnableTransparency')][1],
                    ('VisualStyles', 'SystemMode'): look, ('VisualStyles', 'AppMode'): look,
                    ('MasterThemeSelector', 'MTSM'): 'DABJDKT'}
            wpic = cp.get('Control Panel\\Desktop', 'Wallpaper', fallback='')
            if not (folder and wpic.startswith(folder) and wpic.endswith('x.jpg')):
                probs.append(f'{look}.theme [Control Panel\\Desktop] Wallpaper = {wpic!r}, expected a picture of {folder!r}')
            for (sec, key), v in want.items():
                have = cp.get(sec, key, fallback=None)
                if have != v:
                    probs.append(f'{look}.theme [{sec}] {key} = {have!r}, expected {v!r}')
        wp_inst = wp[wp.index('# ======================================== Install'):]
        if "Set-Content -LiteralPath $file -Encoding Unicode" not in wp_inst or '"Domain OS $k.theme"' not in wp_inst:
            probs.append('Set-Wallpapers.ps1 does not write both themes (UTF-16) to the account\'s Themes folder')
        if "'Domain OS.theme', 'Domain OS Dark.theme', 'Domain OS Light.theme'" not in wp or 'foreach ($f in $themeFiles) { Remove-Item' not in wp:
            probs.append('Set-Wallpapers.ps1 -Restore does not remove the three theme files (2.5.7 and 2.5.8 names)')
        R.check(C, '2.5.8: the .theme files (Dark / Light) are valid INI with the keys Windows needs and their theme\'s colours and folders', probs)

    # 5. Set-Appearance.ps1: OEM entry only when empty, drive / folder icons documented ways, saved before written, Undo
    probs = []
    ap = rd('Set-Appearance.ps1')
    for need, why in [
        ("$oemFields = @('Manufacturer', 'Model', 'SupportURL', 'SupportPhone', 'SupportHours', 'Logo')", 'every maker field is looked at'),
        ("$empty = -not @($oemFields | Where-Object { $now[$_].exists -and $now[$_].data.Trim() }).Count", 'empty = no field with text'),
        ("$ours = $state.oem -and $state.oem.written -and $now['Manufacturer'].data -eq $want['Manufacturer']", 'a re-install keeps its own entry'),
        ("elseif (-not ($empty -or $ours)) {", 'a maker\'s entry is left alone'),
        ("SupportURL   = 'https://6kane1.github.io/DomainOS/'", 'the support URL'),
        ("if (-not $cur.exists -or $cur.data -ne $wrote)", 'Undo puts a value back only while it holds what Domain OS wrote'),
        ("'HKLM:\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Explorer\\DriveIcons'", 'the documented DriveIcons key'),
        ("another program set its icon", 'a drive icon of another program stays'),
        ("IconResource=$folderIcon,0", 'desktop.ini IconResource'),
        ("a desktop.ini Domain OS did not write", 'a foreign desktop.ini stays'),
        ("Test-DomainOSFile $saved", 'the saved file is used only when Domain OS wrote it'),
        ("SHChangeNotify(0x08000000", 'Explorer reads the icons again'),
    ]:
        if need not in ap:
            probs.append(f'Set-Appearance.ps1: {why} ({need} not found)')
    inst = ap[ap.index('# ======================================== Install'):]
    for part, write in (("Set-Part 'drive'", "Set-ItemProperty -LiteralPath (Join-Path $driveKey 'DefaultIcon')"),
                        ("Set-Part 'folder'", 'Set-Content -LiteralPath $ini'),
                        ("Set-Part 'oem' ([ordered]@{ written = $true", 'Set-ItemProperty -LiteralPath $oemKey -Name $n -Value $want[$n]')):
        i, j = inst.find(part), inst.find(write)
        if i < 0 or j < 0 or i > j or 'Save-AppearanceState $state' not in inst[i:j]:
            probs.append(f'Set-Appearance.ps1: the earlier state ({part}) is not saved before {write[:40]}...')
    if re.search(r'exit 1', inst.split('$state = [pscustomobject]', 1)[-1]):
        probs.append('Set-Appearance.ps1: the install part can end with exit 1 (cosmetic: only a broken data folder may)')
    # the OEM decision, run in pwsh: empty / maker / ours
    if ctx.pwsh:
        m = re.search(r'(\$empty = .*?\n)\s*(\$ours = .*?\n)', ap)
        decide = ("$oemFields = @('Manufacturer', 'Model', 'SupportURL', 'SupportPhone', 'SupportHours', 'Logo'); $want = @{ Manufacturer = 'Domain OS' }; "
                  "function T($vals, $written) { $now = @{}; foreach ($n in $oemFields) { $now[$n] = if ($vals.ContainsKey($n)) { @{ exists = $true; data = $vals[$n] } } else { @{ exists = $false; data = $null } } }; "
                  "$state = [pscustomobject]@{ oem = $(if ($written) { [pscustomobject]@{ written = $true } } else { $null }) }; "
                  + (m.group(1) + m.group(2) if m else 'throw "not found"') + "; [bool]($empty -or $ours) }; "
                  "@((T @{} $false), (T @{ Manufacturer = '' ; Model = '  ' } $false), (T @{ Manufacturer = 'ASUS' } $false), (T @{ SupportURL = 'https://x' } $false), "
                  "(T @{ Manufacturer = 'Domain OS'; SupportURL = 'x' } $true), (T @{ Manufacturer = 'Domain OS' } $false), (T @{ Manufacturer = 'Dell' } $true)) -join ','")
        r = subprocess.run([ctx.pwsh, '-NoProfile', '-NonInteractive', '-Command', decide], capture_output=True, text=True, timeout=60, env=ctx.env)
        if r.stdout.strip() != 'True,True,False,False,True,False,False':
            probs.append(f'OEM decision (empty, blank, maker, maker URL, ours again, foreign "Domain OS", maker after ours) = {r.stdout.strip()} {r.stderr[-300:]}, '
                         'expected True,True,False,False,True,False,False')
    # the files it installs
    adir = os.path.join(pb.exe, 'Appearance')
    for n in ('drive.ico', 'folder.ico'):
        p = os.path.join(adir, n)
        b = open(p, 'rb').read() if os.path.exists(p) else b''
        sizes = sorted((b[6 + 16 * i] or 256) for i in range(int.from_bytes(b[4:6], 'little'))) if b[:4] == b'\0\0\1\0' else []
        if not {16, 32, 48, 256} <= set(sizes):
            probs.append(f'Appearance/{n}: icon sizes {sizes} (16, 32, 48 and 256 needed)')
    p = os.path.join(adir, 'oem-logo.bmp')
    b = open(p, 'rb').read() if os.path.exists(p) else b''
    if b[:2] != b'BM' or int.from_bytes(b[18:22], 'little') != 120 or int.from_bytes(b[22:26], 'little', signed=True) not in (120, -120) \
            or int.from_bytes(b[28:30], 'little') != 24:
        probs.append('Appearance/oem-logo.bmp is not a 120 x 120 24-bit BMP')
    if not os.path.exists(os.path.join(ctx.repo, 'tools', 'gen-appearance-assets.py')):
        probs.append('tools/gen-appearance-assets.py (draws the icons and the logo) is missing')
    R.check(C, '2.5.8: Set-Appearance.ps1: About entry only when the maker left it empty (logic run in pwsh), drive / Start '
               'folder icons by documented means and never over another program\'s, earlier state saved first; icons and logo valid', probs)

    # 6. Undo covers the look
    probs = []
    un, ins = rd('Undo-DomainOS.ps1'), rd('Install-DomainOS.ps1')
    for need, why in [("$apScript = Join-Path $PSScriptRoot 'Set-Appearance.ps1'", 'Undo runs Set-Appearance.ps1 -Restore'),
                      ("Test-Path (Join-Path $undoDir 'appearance.json')", 'when Set-Appearance saved something'),
                      ("Invoke-Restore $apScript", 'through Invoke-Restore (-Restore, counted as failed when it fails)'),
                      ("(Join-Path $env:SystemRoot 'Web\\Wallpaper\\Domain OS Light')", 'the light pictures folder is deleted too')]:
        if need not in un:
            probs.append(f'Undo-DomainOS.ps1: {why}')
    if "(Join-Path $here 'Set-Appearance.ps1')" not in ins:
        probs.append('Install-DomainOS.ps1 does not copy Set-Appearance.ps1 with the tools (Undo runs it from there)')
    rest = ap[ap.index('if ($Restore) {'):ap.index('# ======================================== Install')]
    for need in ('$shortcuts.Values', 'Remove-Item -LiteralPath $themesOut -Recurse', "'DefaultIcon') -Recurse", 'desktop.ini', 'Remove-ItemProperty -LiteralPath $oemKey',
                 "if ($bad -gt 0) { Write-Log 'Something of the look was not put back: appearance.json is kept for the next Undo'; exit 1 }"):
        if need not in rest:
            probs.append(f'Set-Appearance.ps1 -Restore does not contain {need}')
    for f in ('README.md', 'README.ru.md'):
        txt = open(os.path.join(ctx.repo, f), encoding='utf-8').read()
        for need in ('theme-dark', 'theme-light', 'theme-keep', 'OEMInformation', 'DriveIcons', 'appearance.json', 'Domain OS Light'):
            if need not in txt:
                probs.append(f'{f}: does not describe {need}')
    wn = rd(os.path.join('Guide', 'whats-new.html'))
    m = re.search(r'\{ v: "2\.5\.8"', wn)
    top = wn[m.start():wn.find('{ v: "', m.end())] if m else ''
    for w in ('Domain OS Dark', 'Domain OS Light', 'Keep the Windows look', 'Оставить вид Windows', 'About', 'Themes'):
        if w not in top:
            probs.append(f'whats-new.html 2.5.8 does not mention "{w}"')
    R.check(C, '2.5.8: Undo puts the look back (colours via Save-State, wallpapers and themes via Set-Wallpapers, icons / '
               'About / shortcuts via Set-Appearance, both picture folders); READMEs and What\'s new describe it', probs)


# =================================================================================================================
# D. PowerShell static
# =================================================================================================================
def area_D(R, ctx):
    pb = ctx.pb
    files = ctx.ps_files
    st = ctx.static
    if not st:
        R.add(D, 'PowerShell AST analysis ran', FAIL, ctx.static_error or 'no output')
        return
    R.add(D, f'PowerShell AST analysis ran on {len(files)} scripts', PASS)
    # Log scanning must be case-sensitive: "Restored: 0 items. Failed: 0." (Undo's summary) is not a failure. 2.1.9's check
    # used -match (case-insensitive) and reported its own Undo dry run as FAIL.
    probs = []
    for f in files:
        txt = open(f, encoding='utf-8-sig').read()
        for i, line in enumerate(txt.split('\n'), 1):
            if re.search(r"-match\s+'[^']*FAILED", line) or re.search(r'-match\s+"[^"]*FAILED', line):
                probs.append(f'{rel(ctx, f)}:{i}: FAILED matched with -match (case-insensitive) - use -cmatch')
    R.check(D, 'log lines are searched for FAILED case-sensitively (-cmatch), so "Failed: 0" is not a failure', probs)
    for f in files:
        r = st.get(f)
        rp = rel(ctx, f)
        R.check(D, f'{rp}: parses without errors', [f'{rp}:{e}' for e in r['errors']])
    R.check(D, 'Windows PowerShell 5.1 compatibility (no ??, ?:, &&, ?., PS7-only cmdlets/parameters/.NET APIs)',
            [f'{rel(ctx, f)}:{c}' for f in files for c in st[f]['compat']])
    R.check(D, 'no $null passed to a .NET string parameter ([NullString]::Value instead; the 2.1.4 bug)',
            [f'{rel(ctx, f)}:{c}' for f in files for c in st[f]['nullArgs']])
    # UTF-8 BOM
    probs, comment_only = [], []
    for f in files:
        b = open(f, 'rb').read()
        if any(c > 127 for c in b) and not b.startswith(b'\xef\xbb\xbf'):
            lines = [i + 1 for i, l in enumerate(b.split(b'\n')) if any(c > 127 for c in l)]
            probs.append(f'{rel(ctx, f)}: non-ASCII on line(s) {lines[:8]} but no UTF-8 BOM (Windows PowerShell 5.1 reads it in the ANSI code page, e.g. 1251: "—" becomes "вЂ”")')
    R.check(D, 'every script with non-ASCII characters has a UTF-8 BOM', probs)
    # the AME environment: scripts the playbook runs get SYSTEM's environment for %USERNAME% etc.
    ame_scripts = set()
    for a in pb.actions():
        inv = ame.ps_invocation(a)
        if inv and inv[0].startswith('.\\'):
            ame_scripts.add(os.path.join(pb.exe, inv[0][2:]))
    common = os.path.join(pb.exe, 'DomainOS-Common.ps1')
    probs, infos = [], []
    for f in files:
        for e in st[f]['env']:
            loc = f'{rel(ctx, f)}:{e["line"]}'
            in_log = re.search(r'Write-(Log|Host|DomainOSNote)\s+["(].*\$env:' + e['var'], e['text'], re.I)
            if e['var'] in ('USERNAME', 'USERDOMAIN'):
                if e['explained'] or in_log:
                    continue
                if f in ame_scripts or f == common:
                    probs.append(f'{loc}: $env:{e["var"]} in a script the playbook runs (AME gives SYSTEM\'s environment: it is the computer account): {e["text"][:140]}')
                else:
                    infos.append(f'{loc}: $env:{e["var"]} (runs as the user, but must match what the AME-run scripts wrote): {e["text"][:120]}')
            elif e['var'] in ('APPDATA', 'LOCALAPPDATA', 'USERPROFILE') and f in ame_scripts and not e['explained']:
                infos.append(f'{loc}: $env:{e["var"]} in a script AME runs (SYSTEM\'s profile if the environment is SYSTEM\'s): {e["text"][:120]}')
    R.check(D, '$env:USERNAME / USERDOMAIN not used for per-user paths in scripts AME runs (or explained in a comment)', probs)
    if infos:
        R.add(D, 'per-user environment variables in AME-run / Undo scripts (verify on Windows)', INFO, '\n'.join(infos))
    # forbidden commands in script code (comments are not code: only command and string tokens of the AST)
    probs = []
    for f in files:
        for c in st[f]['commands']:
            for rx, what in ame.FORBIDDEN_COMMANDS:
                if re.search(rx, c['text'], re.I):
                    probs.append(f'{rel(ctx, f)}:{c["line"]}: {what}: {c["text"][:120]}')
            if re.match(r'(Set|Add|Remove)-MpPreference|Disable-WindowsOptionalFeature|Uninstall-WindowsFeature', c['name'], re.I):
                probs.append(f'{rel(ctx, f)}:{c["line"]}: {c["name"]}')
        for s in st[f]['strings']:
            t = s['text'] if isinstance(s['text'], str) else ''
            if re.search(r'(sc(\.exe)?\s+(config|delete)\s+(sysmain|windefend|wscsvc))|DisableAntiSpyware|EnableVirtualizationBasedSecurity|HypervisorEnforcedCodeIntegrity', t, re.I):
                probs.append(f'{rel(ctx, f)}:{s["line"]}: string touches a protected component: {t[:100]}')
    R.check(D, 'no script touches Defender, VBS/HVCI, TPM, Secure Boot or SysMain (code, not comments)', probs)
    # every script is used; Install -Part Tools copies what Undo needs
    inst = open(os.path.join(pb.exe, 'Install-DomainOS.ps1'), encoding='utf-8-sig').read()
    copied = set()
    for line in inst.split('\n'):
        if 'Copy-Item' in line and '$tools' in line:
            copied |= set(re.findall(r"Join-Path \$here '([^']+\.(?:ps1|json))'", line))
    if not copied:
        R.add(D, 'Install-DomainOS -Part Tools copy list found', FAIL, 'no "Copy-Item ... -Destination $tools" line in Install-DomainOS.ps1')
    alltext = '\n'.join(open(f, encoding='utf-8-sig', errors='replace').read() for f in files) + '\n'.join(
        open(os.path.join(pb.root, r_), encoding='utf-8').read() for r_ in pb.docs)
    probs = []
    for f in files:
        b = os.path.basename(f)
        if b == 'Run-Setup.ps1':
            continue  # the entry point of Domain OS Setup (DomainOS-Setup.exe starts it), not of AME Wizard
        if b not in alltext.replace(open(f, encoding='utf-8-sig', errors='replace').read(), ''):
            probs.append(f'{rel(ctx, f)} is not used by any task file or script')
    R.check(D, 'every script is used by a task file or another script', probs)
    probs = []
    undo = open(os.path.join(pb.exe, 'Undo-DomainOS.ps1'), encoding='utf-8-sig').read()
    for need in set(re.findall(r"Join-Path \$PSScriptRoot '([^']+\.ps1)'", undo)):
        if need not in copied:
            probs.append(f'Undo-DomainOS.ps1 uses {need} from its own folder but Install-DomainOS.ps1 -Part Tools does not copy it')
    for c in copied:
        if not os.path.isfile(os.path.join(pb.exe, c)):
            probs.append(f'Install-DomainOS.ps1 -Part Tools copies {c}, which does not exist')
    R.check(D, 'Install-DomainOS -Part Tools copies every script Undo runs from Program Files', probs)
    # scripts that write the protected data folder use DomainOS-Common and never trust a file without Test-DomainOSFile
    probs = []
    for f in files:
        t = open(f, encoding='utf-8-sig').read()
        if re.search(r'ConvertFrom-Json', t) and re.search(r"DomainOSData|ProgramData", t) and 'Test-DomainOSFile' not in t \
                and os.path.basename(f) not in ('DomainOS-Common.ps1', 'Check-DomainOS.ps1', 'Run-Setup.ps1'):  # Run-Setup reads only setup-plan.json next to itself
            probs.append(f'{rel(ctx, f)} reads JSON from the data folder without Test-DomainOSFile')
        for c in st[f]['commands']:
            if re.search(r'reg(\.exe)?["\']?\s+import', c['text'], re.I):
                probs.append(f'{rel(ctx, f)}:{c["line"]}: "reg import" (Import-DomainOSRegFile checks each value instead)')
    R.check(D, 'saved files are read only after Test-DomainOSFile; no reg.exe import', probs)
    chk = os.path.join(pb.exe, 'Check-DomainOS.ps1')
    if not os.path.exists(chk):
        R.add(D, 'Check-DomainOS.ps1 (final check) analysed', SKIP, 'Executables/Check-DomainOS.ps1 is not there yet')
    # 2.5.1: the third-party tweak section only reads: no registry, service, bcdedit or powercfg writes, and it runs
    if os.path.exists(chk):
        src = open(chk, encoding='utf-8-sig').read()
        probs = []
        i = src.find('function Test-TweakLeftovers')
        if i < 0: probs.append('function Test-TweakLeftovers is missing')
        else:
            body = src[i:src.find('\nfunction ', i + 10)]
            code = re.sub(r"'[^'\n]*'|\"(?:[^\"\n`]|`.)*\"", '""', body)   # strings (the advice texts) do not count
            for w in ('Set-ItemProperty', 'New-ItemProperty', 'Remove-ItemProperty', 'Set-Service', 'Stop-Service', 'Start-Service',
                      'Enable-MMAgent', 'Disable-MMAgent', 'Set-NetOffloadGlobalSetting', '/set', '/deletevalue', '/setacvalueindex', '.SetValue(', 'DeleteValue'):
                if w in code: probs.append(f'writes: {w}')
            if "Write-Section 'Third-party tweaks'" not in src or src.count('Test-TweakLeftovers') < 2: probs.append('the section is not called')
        R.check(D, 'Check-DomainOS: the third-party tweak section is read-only and runs', probs)
    # self-test of the analyzer on a sample of bad code
    sample = os.path.join(ctx.tmp, 'bad-sample.ps1')
    with open(sample, 'w', encoding='utf-8') as fh:
        fh.write('$a = $b ?? 1\n$c = $x ? 1 : 2\ngit pull && echo ok\n$d = ${o}?.Name\n[IO.File]::Replace("a", "b", $null)\n'
                 'Get-Content x | ConvertFrom-Json -AsHashtable\n1..3 | ForEach-Object -Parallel { $_ }\n$p = [IO.Path]::GetRelativePath("a","b")\n'
                 'Join-Path a b c\n"a--b".Split("--")\nif ($IsWindows) { }\n$u = "$env:USERNAME"\n')
    r = subprocess.run([ctx.pwsh, '-NoProfile', '-File', os.path.join(ctx.tests, 'ps', 'Static.ps1'), sample], capture_output=True, text=True, timeout=120, env=ctx.env)
    try:
        s = json.loads(r.stdout)[sample]
        need = ['??', '?:', '&&', '?.', 'AsHashtable', 'Parallel', 'GetRelativePath', 'more than two paths', 'EACH character', 'IsWindows']
        miss = [n for n in need if not any(n in c for c in s['compat'])]
        if not s['nullArgs']:
            miss.append('$null into File.Replace')
        if not any(e['var'] == 'USERNAME' for e in s['env']):
            miss.append('$env:USERNAME')
        R.check(D, f'self-test: the analyzer finds {len(need) + 2} kinds of problems in a bad sample', [f'not found: {m}' for m in miss])
    except Exception as ex:
        R.add(D, 'self-test: the analyzer finds problems in a bad sample', FAIL, f'{ex}: {r.stdout[:300]} {r.stderr[:300]}')
    # Domain OS Setup's runner, dry run with every option: each registry line names ONE key path (the first VMware run
    # joined both user roots into one bogus path and wrote there without an error), HKCU goes to both roots.
    runner = os.path.join(pb.exe, 'Run-Setup.ps1')
    if os.path.exists(runner) and ctx.pwsh:
        plan = json.load(open(os.path.join(pb.exe, 'setup-plan.json'), encoding='utf-8'))
        opts = ','.join(o['name'] for pg in plan['pages'] for o in pg['options'])
        data = os.path.join(ctx.tmp, 'setup-whatif')
        os.makedirs(data, exist_ok=True)
        r = subprocess.run([ctx.pwsh, '-NoProfile', '-File', runner, '-Options', opts, '-WhatIf'], capture_output=True, text=True,
                           timeout=300, env=dict(ctx.env, ProgramData=data))
        probs = []
        lines = [l for l in r.stdout.splitlines() if '(WhatIf) set ' in l or '(WhatIf) delete ' in l or '(WhatIf) key ' in l]
        for l in lines:
            path = l.split('(WhatIf) ', 1)[1].split(' ', 1)[1]
            if path.count('HKEY_') != 1:
                probs.append(f'more than one key in one path: {l.strip()[:160]}')
        cu = [l for l in lines if 'S-1-5-21-WHATIF-1001\\' in l]
        de = [l for l in lines if 'DOS_Default\\' in l]
        if not cu or len(cu) != len(de):
            probs.append(f'HKCU lines: {len(cu)} for the account, {len(de)} for the Default profile (expected the same, more than 0)')
        if r.returncode != 0 or 'Done:' not in r.stdout:
            probs.append(f'dry run failed (exit {r.returncode}): {r.stdout[-300:]} {r.stderr[-300:]}')
        R.check(D, f'Run-Setup.ps1 dry run: {len(lines)} registry steps, each one key path, HKCU for the account and the Default profile', probs[:8])


# =================================================================================================================
# E. Pester
# =================================================================================================================
def area_E(R, ctx, proc_result):
    code, out, xml_path, dur = proc_result
    if not os.path.exists(xml_path):
        R.add(E, 'Pester ran', FAIL, f'no result file (exit {code}): {out[-2000:]}')
        return
    root = ET.parse(xml_path).getroot()
    n = 0
    for tc in root.iter('test-case'):
        n += 1
        name = tc.get('name') or tc.get('description')
        res = tc.get('result')
        if res == 'Success':
            R.add(E, name, PASS)
        elif res in ('Ignored', 'Inconclusive', 'Skipped', 'NotRunnable'):
            R.add(E, name, SKIP, res)
        else:
            msg = tc.find('.//message')
            st = tc.find('.//stack-trace')
            R.add(E, name, FAIL, ((msg.text if msg is not None else '') + '\n' + (st.text if st is not None else ''))[:1500])
    if n == 0:
        R.add(E, 'Pester ran tests', FAIL, out[-2000:])
    bad_containers = re.findall(r'\[-\] (/\S+\.Tests\.ps1) failed', out)
    for c in bad_containers:
        R.add(E, f'{os.path.basename(c)} loads', FAIL, out[out.find(c):][:1500])


# =================================================================================================================
# F. Guide pages
# =================================================================================================================
def _page(ctx, path, lang='en-US', *actions):
    r = subprocess.run(['node', os.path.join(ctx.tests, 'js', 'run-page.js'), path, lang, *actions], capture_output=True, text=True, timeout=60)
    if r.returncode != 0:
        raise AssertionError(f'node failed: {r.stderr[-800:]}')
    return json.loads(r.stdout)


def area_F(R, ctx):
    g = os.path.join(ctx.pb.exe, 'Guide')
    wn = os.path.join(g, 'whats-new.html')
    if not shutil.which('node'):
        R.add(F, 'node is available', FAIL, 'node not found: install Node.js')
        return
    text = open(wn, encoding='utf-8').read()

    def first_note():
        m = re.search(r'NOTES = \[\s*\{ v: "([^"]+)", date: "(\d{4}-\d\d-\d\d)"', text)
        assert m, 'whats-new.html: NOTES[0] not found'
        assert m.group(1) == ctx.pb.conf.version, f'whats-new.html: first entry is {m.group(1)}, playbook.conf is {ctx.pb.conf.version}'
    R.run(F, 'whats-new.html: the first NOTES entry is the playbook version', first_note)

    def toolbox_version():
        # 2.3.2: playbook.conf names the Toolbox it ships (apbx-build.yml refuses any other exe); the version must be the
        # Toolbox source's own (release number, without -testN), and the What's new entry must name the same Toolbox.
        conf = open(os.path.join(ctx.pb.root, 'playbook.conf'), encoding='utf-8').read()
        m = re.search(r'<!-- Toolbox (\d+\.\d+\.\d+)\b', conf)
        assert m, 'playbook.conf: no "<!-- Toolbox N.N.N" line (apbx-build.yml checks it)'
        found, v = False, None
        for root in (os.path.join(ctx.pb.root, '..', 'toolbox'), ctx.toolbox):
            f = os.path.join(root or '', 'core', 'Cargo.toml')      # the native Toolbox (1.17.0+)
            if os.path.exists(f):
                found = True
                v = re.search(r'^\[package\][^\[]*?^version = "(\d+\.\d+\.\d+)', open(f, encoding='utf-8').read(), re.M | re.S); break
        if found:
            assert v and v.group(1) == m.group(1), f'playbook.conf ships Toolbox {m.group(1)}, the Toolbox source is {v.group(1) if v else "?"}'
        first = text[text.index('NOTES = ['):][:1500]
        assert 'Toolbox' not in first or m.group(1) in first or 'Toolbox' not in first.split('groups')[1][:400], \
            f'whats-new.html: the first entry names a Toolbox other than {m.group(1)}'
    R.run(F, 'playbook.conf names the Toolbox version of the source', toolbox_version)

    def readme_versions():
        # 2.3.2 (review point 6): every "Domain-OS-N.N.N.apbx" the READMEs name is the version of playbook.conf
        bad = []
        for name in ('README.md', 'README.ru.md'):
            f = os.path.join(ctx.pb.root, '..', name)
            if not os.path.exists(f): continue
            for v in set(re.findall(r'Domain-OS-(\d+\.\d+\.\d+)\.apbx', open(f, encoding='utf-8').read())):
                if v != ctx.pb.conf.version: bad.append(f'{name}: Domain-OS-{v}.apbx')
        assert not bad, f'playbook.conf is {ctx.pb.conf.version}, but ' + ', '.join(bad)
    R.run(F, 'the READMEs name the playbook version of playbook.conf', readme_versions)

    def both(lang, act, expect_lang, word):
        d = _page(ctx, wn, lang, *act)
        assert d['ok'], d['error']
        assert d['lang'] == expect_lang, f'language {d["lang"]}, expected {expect_lang}'
        assert d['langOn'] == [expect_lang], f'highlighted button {d["langOn"]}'
        assert ctx.pb.conf.version in d['text']['h1'], f'h1 "{d["text"]["h1"]}" does not name {ctx.pb.conf.version}'
        assert word in d['text']['h1'], f'h1 "{d["text"]["h1"]}" is not in the expected language'
        lst = d['html']['list']
        assert lst.count('<section') >= 1 and '<li>' in lst, 'no entries rendered'
        assert 'undefined' not in lst and 'null' not in lst, 'an entry is missing a translation (undefined/null rendered)'
        return d
    R.run(F, 'whats-new.html renders in English (browser en-US)', both, 'en-US', [], 'en', "What's new")
    R.run(F, 'whats-new.html renders in Russian (browser ru-RU)', both, 'ru-RU', [], 'ru', 'Что нового')
    R.run(F, 'whats-new.html: the language buttons switch en -> ru', both, 'en-US', ['lang:ru'], 'ru', 'Что нового')

    def notes_complete():
        # every item has both languages, versions are descending and dates ISO
        script = re.search(r'const NOTES = (\[[\s\S]*?\n\]);', text)
        assert script, 'NOTES array not found'
        js = f'const N = {script.group(1)}; const bad = []; let prev = null;' \
             'for (const n of N) { if (!/^\\d+\\.\\d+\\.\\d+$/.test(n.v)) bad.push("version " + n.v);' \
             'if (prev && prev.localeCompare(n.v, undefined, {numeric: true}) <= 0) bad.push("order " + prev + " then " + n.v); prev = n.v;' \
             'for (const g of n.groups) { if (!g.en || !g.ru) bad.push(n.v + ": group without en/ru");' \
             'for (const x of g.items) if (!x.en || !x.ru) bad.push(n.v + ": item without en/ru: " + (x.en || x.ru)); } }' \
             'console.log(JSON.stringify(bad));'
        r = subprocess.run(['node', '-e', js], capture_output=True, text=True, timeout=30)
        assert r.returncode == 0, r.stderr[-500:]
        bad = json.loads(r.stdout)
        assert not bad, '; '.join(bad)
    R.run(F, 'whats-new.html: every entry and item has English and Russian, versions descending', notes_complete)
    guide = os.path.join(g, 'guide.html')

    def guide_sample():
        d = _page(ctx, guide, 'en-US', 'click:0')
        assert d['ok'], d['error']
        assert re.match(r'\d+ of \d+ done', d['text']['count']), d['text']['count']
        assert d['storage'], 'clicking a step did not save it'
        assert d['clicks'] == ['net'], d['clicks']
    R.run(F, 'guide.html (preview data) runs in node, a step can be marked done and is saved', guide_sample)
    # the guide generated by New-DriverGuide.ps1 with fake hardware
    profiles = {'amd-nvidia': ('en', 'asus', 'amd', 'nvidia'), 'intel-amd-ru': ('ru', 'msi', 'intel', 'amd'), 'basic': ('en', '', '', 'intel')}
    for prof, (lang, board, cpu, gpu) in profiles.items():
        def gen(prof=prof, lang=lang, board=board, cpu=cpu, gpu=gpu):
            out = os.path.join(ctx.tmp, 'guide-' + prof)
            r = subprocess.run([ctx.pwsh, '-NoProfile', '-NonInteractive', '-File', os.path.join(ctx.tests, 'ps', 'MakeGuide.ps1'), g, prof, out],
                               capture_output=True, text=True, timeout=120, env=ctx.env)
            assert r.returncode == 0, (r.stdout + r.stderr)[-1500:]
            path = r.stdout.strip().splitlines()[-1]
            html = open(path, encoding='utf-8').read()
            m = re.search(r'/\*DATA\*/(.*?)/\*END\*/', html, re.S)
            assert m, 'no DATA block in the generated guide'
            data = json.loads(m.group(1))
            assert data['lang'] == lang and data['boardVendor'] == board and data['cpuVendor'] == cpu, \
                f'detected lang/board/cpu {data["lang"]}/{data["boardVendor"]}/{data["cpuVendor"]}, expected {lang}/{board}/{cpu}'
            assert data['gpus'] and data['gpus'][0]['vendor'] == gpu, f'GPU vendor {data["gpus"]}, expected {gpu}'
            assert isinstance(data['gpus'], list) and isinstance(data['net'], list) and isinstance(data['problems'], list), 'lists must stay JSON arrays'
            assert '</script' not in m.group(1).lower(), 'the data block can close the script tag'
            d = _page(ctx, path, 'en-US')
            assert d['ok'], d['error']
            assert d['lang'] == lang
            assert '<script>' not in d['html']['steps'], 'device names are not escaped'
            if prof == 'basic':
                assert 'Microsoft Basic Display Adapter' in d['html']['steps'] and 'class="state bad"' in d['html']['steps'], 'the basic adapter is not shown as a problem'
            d2 = _page(ctx, path, 'en-US', 'lang:ru' if lang == 'en' else 'lang:en')
            assert d2['ok'] and d2['lang'] != lang, 'language switch failed'
        R.run(F, f'New-DriverGuide.ps1 with fake hardware ({prof}): vendors detected, page renders in both languages, names escaped', gen)


# =================================================================================================================
# I. built archive
# =================================================================================================================
def area_I(R, ctx):
    ver = ctx.pb.conf.version
    ap = os.path.join(ctx.repo, f'Domain-OS-{ver}.apbx')
    if not os.path.exists(ap):
        R.add(I, f'Domain-OS-{ver}.apbx contents', SKIP, f'{os.path.basename(ap)} not built yet (build.sh builds it after the tests)')
        return
    newer = [f for f in ctx.ps_files + [os.path.join(ctx.pb.root, r_) for r_ in ctx.pb.docs] + [ctx.pb.conf_path] if os.path.getmtime(f) > os.path.getmtime(ap)]
    if newer:
        R.add(I, f'{os.path.basename(ap)} contents', SKIP, f'the archive is older than {len(newer)} source file(s) (e.g. {rel(ctx, newer[0])}): it is checked again after build.sh packs it')
        return
    if not shutil.which('7zr'):
        R.add(I, '7zr available', SKIP, '7zr not installed')
        return
    r = subprocess.run(['7zr', 'l', '-slt', '-pmalte', ap], capture_output=True, text=True, timeout=300)
    R.ok(I, f'{os.path.basename(ap)} opens with the password AME expects', r.returncode == 0, (r.stdout + r.stderr)[-800:])
    if r.returncode != 0:
        return
    names = {l[7:].replace('\\', '/') for l in r.stdout.splitlines() if l.startswith('Path = ')}
    names.discard(ap)
    probs = []
    for need in ('playbook.conf', 'Configuration/main.yml'):
        if need not in names:
            probs.append(f'{need} is not at the archive root')
    for relp in ctx.pb.docs:
        if relp.replace('\\', '/') not in names:
            probs.append(f'{relp} is not in the archive')
    for a in ctx.pb.actions():
        inv = ame.ps_invocation(a)
        if inv and inv[0].startswith('.\\') and 'Executables/' + inv[0][2:].replace('\\', '/') not in names:
            probs.append(f'{a.where()}: {inv[0]} is not in the archive')
    for f in ctx.ps_files:
        rp = os.path.relpath(f, ctx.pb.root).replace('\\', '/')
        if rp not in names:
            probs.append(f'{rp} is not in the archive')
    if 'Executables/DomainScheduler.exe' not in names:
        probs.append('Executables/DomainScheduler.exe is not in the archive (Install -Part Scheduler fails)')
    R.check(I, 'every file the YAML and scripts reference is in the archive', probs)
