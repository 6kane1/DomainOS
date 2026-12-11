#!/usr/bin/env python3
"""Domain OS Setup - writes playbook/Executables/setup-plan.json, the plan Domain OS Setup runs instead of AME Wizard.

Run from anywhere: python3 tools/gen-setup.py   (build.sh runs it before packing)

The plan is the playbook itself, nothing new: Configuration/main.yml with its !task includes followed in order, every
action with all its fields as written and its source (file:line), plus the option pages of playbook.conf (their text,
the option names and which are ticked by default) and the version. The runner (Executables/Run-Setup.ps1) executes it
with AME Wizard's documented semantics (owner 2026-12-09: our own installer, an options page, Check Domain OS after it).

Build checks (exit code 1, nothing written): an action kind the runner does not know, an option the pages do not offer,
a !task that does not exist.
"""
import importlib.util
import json
import os
import sys
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
spec = importlib.util.spec_from_file_location('ge', os.path.join(ROOT, 'tools', 'gen-expected.py'))
ge = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ge)

OUT = os.path.join(ge.PLAYBOOK, 'Executables', 'setup-plan.json')
KNOWN = {'writeStatus', 'run', 'task', 'registryValue', 'registryKey', 'service', 'scheduledTask', 'appx'}
# Options of a radio page that replaced checkbox options of earlier versions: the radio option whose conditions all hold
# for the options recorded on the PC (HKLM\SOFTWARE\Domain OS\Options) is preselected; '!name' = not recorded.
# 2.5.8: the look replaced "wallpaper" and "ui-dark" (both on by default before).
LEGACY = {
    'theme-dark': ['wallpaper', 'ui-dark'],      # wallpapers + dark mode: the old default
    'theme-light': ['wallpaper', '!ui-dark'],    # wallpapers without dark mode
    'theme-keep': ['!wallpaper'],                # no Domain OS wallpapers: the look is left alone
}


def pages():
    conf = ET.parse(os.path.join(ge.PLAYBOOK, 'playbook.conf')).getroot()
    version = (conf.findtext('Version') or '').strip()
    pages.builds = [b.text.strip() for b in conf.iter('string') if b.text and b.text.strip().isdigit()]
    out = []
    for page in list(conf.find('FeaturePages')):
        opts = []
        if page.tag == 'CheckboxPage':
            for o in page.iter('CheckboxOption'):
                opts.append({'name': (o.findtext('Name') or '').strip(), 'text': (o.findtext('Text') or '').strip(),
                             'default': (o.get('IsChecked') or 'true').lower() != 'false'})
            out.append({'description': page.get('Description', ''), 'options': opts})
        elif page.tag == 'RadioPage':
            # One of the options is chosen (AME Wizard's radio buttons; Domain OS Setup shows them the same way):
            # DefaultOption is on, the others off. "was": how a PC set up by a version before this page existed maps to
            # it (Domain OS Setup preselects that choice instead of the default; see LEGACY).
            default = page.get('DefaultOption', '')
            for o in page.iter('RadioOption'):
                n = (o.findtext('Name') or '').strip()
                opt = {'name': n, 'text': (o.findtext('Text') or '').strip(), 'default': n == default}
                if n in LEGACY:
                    opt['was'] = LEGACY[n]
                opts.append(opt)
            if default not in [o['name'] for o in opts]:
                ge.err(f'playbook.conf: RadioPage "{page.get("Description", "")}" has no DefaultOption among its options')
            out.append({'description': page.get('Description', ''), 'options': opts, 'radio': True})
        else:
            ge.err(f'playbook.conf: page type {page.tag} is not known to Domain OS Setup')
    return version, out


def walk(rel, plan, seen):
    if rel in seen:
        ge.err(f'{rel}: included twice')
        return
    seen.add(rel)
    acts, _ = ge.actions_of(rel)
    for kind, fields, line in acts:
        if kind not in KNOWN:
            ge.err(f'{rel}:{line}: action !{kind} is not known to Domain OS Setup')
            continue
        if kind == 'task':
            sub = str(fields.get('path', '')).replace('\\', '/')
            if not os.path.isfile(os.path.join(ge.CONF_DIR, sub)):
                ge.err(f'{rel}:{line}: !task {sub} does not exist')
                continue
            walk(sub, plan, seen)
            continue
        plan.append({'kind': kind, 'src': f'{rel}:{line}', **fields})


def main():
    version, pgs = pages()
    names = {o['name'] for p in pgs for o in p['options']}
    plan = []
    walk('main.yml', plan, set())
    for a in plan:
        for key in ('option',):
            v = str(a.get(key, '')).lstrip('!')
            if v and v not in names:
                ge.err(f"{a['src']}: option '{v}' is not offered by playbook.conf")
        for v in a.get('options', []) or []:
            if str(v).lstrip('!') not in names:
                ge.err(f"{a['src']}: option '{v}' is not offered by playbook.conf")
    if ge.errors:
        for e in ge.errors:
            print('gen-setup:', e, file=sys.stderr)
        sys.exit(1)
    doc = {'format': 1, 'version': version, 'builds': pages.builds, 'pages': pgs, 'actions': plan}
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(doc, f, ensure_ascii=False, indent=1)
        f.write('\n')
    print(f'gen-setup: {len(plan)} actions, {len(names)} options -> {os.path.relpath(OUT, ROOT)}')


if __name__ == '__main__':
    main()
