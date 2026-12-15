#!/usr/bin/env python3
"""Domain OS - posts the knowledge base to a Discord forum channel: one thread per SECTION (English only).

    python3 tools/kb-discord.py <forum-channel-id> --dry            # prints what it would post, sends nothing
    python3 tools/kb-discord.py <forum-channel-id> [--section start,guides] [--limit N] [--state FILE]

Owner 15.12.2026: 48 threads were too many. Each section is one thread: the first message is the section card, then
cards with every article (title linked to its site page + summary), several per message. The big generated
sections (reference, check) list their areas with the number of pages and a link instead of every card; versions
list every version. Cards are Discord components with the white accent bar of the Discord style. Technical, short, English only,
no reactions. The Discord bot token is read from the environment variable DISCORD_BOT_TOKEN (never from a file in
the repository). Articles already posted are remembered in the state file (default:
~/.cache/domainos/kb-discord-<channel>.json, id -> thread id) and skipped, so a second run only posts new articles.
Generated reference and check cards are left out by default (hundreds of threads); add them with --section.
"""
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request

import yaml

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KB_EN = os.path.join(ROOT, 'docs', 'kb', 'en')
SITE = 'https://6kane1.github.io/DomainOS/kb/'
API = 'https://discord.com/api/v10'
DEFAULT_SECTIONS = ['start', 'guides', 'research', 'toolbox']
ORDER = ['start', 'guides', 'reference', 'toolbox', 'check', 'research', 'versions']


def articles(sections):
    out = []
    for sec in sections:
        d = os.path.join(KB_EN, sec)
        if not os.path.isdir(d):
            continue
        for fn in sorted(os.listdir(d)):
            if not fn.endswith('.md'):
                continue
            with open(os.path.join(d, fn), encoding='utf-8') as f:
                text = f.read()
            m = re.match(r'^---\n(.*?)\n---', text, re.S)
            if not m:
                continue
            meta = yaml.safe_load(m.group(1)) or {}
            out.append({'id': str(meta['id']), 'title': str(meta['title']), 'section': sec,
                        'summary': str(meta.get('summary') or ''), 'order': int(meta.get('order') or 0)})
    out.sort(key=lambda a: (ORDER.index(a['section']) if a['section'] in ORDER else 99, a['order'], a['id']))
    return out


TITLES = {'start': 'Getting started', 'guides': 'Guides', 'reference': 'Reference of changes', 'toolbox': 'Toolbox tools',
          'check': 'Check results', 'research': 'Research', 'versions': 'Versions'}
WHITE = 0xFFFFFF
MAX_TEXT = 3600   # Discord allows 4000 characters of text per message with components


def meta_of(path):
    with open(path, encoding='utf-8') as f:
        m = re.match(r'^---\n(.*?)\n---', f.read(), re.S)
    return (yaml.safe_load(m.group(1)) or {}) if m else {}


def url(sec, aid):
    return f'{SITE}{sec}/{aid}.html'


def section_items(sec):
    """(lines, intro): one markdown block per item of the section."""
    d = os.path.join(KB_EN, sec)
    if not os.path.isdir(d):
        return [], ''
    idx = os.path.join(d, 'index.md')
    intro = str(meta_of(idx).get('summary') or '') if os.path.exists(idx) else ''
    arts = [a for a in articles([sec]) if a['id'] != 'index']
    if sec in ('reference', 'check'):
        groups = {}
        for fn in sorted(os.listdir(d)):
            if fn.endswith('.md') and fn != 'index.md':
                m = meta_of(os.path.join(d, fn))
                groups.setdefault(str(m.get('area') or 'other'), []).append(m)
        out = []
        for area, ms in groups.items():
            head = [m for m in ms if str(m.get('id')) == area]
            cards = [m for m in ms if str(m.get('id')) != area]
            if head:
                h = head[0]
                out.append(f"**[{h['title']}]({url(sec, area)})** \u00b7 {len(cards)} pages\n{h.get('summary') or ''}".strip())
            else:
                names = ', '.join(str(m['title']) for m in cards[:4]) + (' and more' if len(cards) > 4 else '')
                out.append(f"**{area.replace('-', ' ').capitalize()}** \u00b7 {len(cards)} pages\n{names}")
        return out, intro
    return [f"**[{a['title']}]({url(sec, a['id'])})**\n{a['summary']}".strip() for a in arts], intro


def batches(items):
    out, cur, n = [], [], 0
    for it in items:
        if cur and n + len(it) + 40 > MAX_TEXT:
            out.append(cur); cur, n = [], 0
        cur.append(it); n += len(it) + 40
    if cur:
        out.append(cur)
    return out


def card(blocks):
    comps = []
    for i, b in enumerate(blocks):
        if i:
            comps.append({'type': 14, 'divider': True, 'spacing': 1})
        comps.append({'type': 10, 'content': b})
    return {'flags': 1 << 15, 'components': [{'type': 17, 'accent_color': WHITE, 'components': comps}], 'allowed_mentions': {'parse': []}}


def section_messages(sec):
    items, intro = section_items(sec)
    head = f"## {TITLES.get(sec, sec)}\n{intro}\n\n{len(items)} {'areas' if sec in ('reference', 'check') else 'articles'} \u00b7 [open on the site]({SITE}{sec}/index.html)"
    return [card([head])] + [card(b) for b in batches(items)]


def call(token, method, path, body):
    req = urllib.request.Request(f'{API}{path}', data=json.dumps(body).encode(), method=method, headers={
        'Authorization': f'Bot {token}', 'Content-Type': 'application/json', 'User-Agent': 'DomainOS-KB (https://github.com/6kane1/DomainOS, 1.0)'})
    for _ in range(6):
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                return json.loads(r.read().decode())
        except urllib.error.HTTPError as e:
            if e.code == 429:
                time.sleep(float(json.loads(e.read().decode() or '{}').get('retry_after', 5)) + 0.5)
                continue
            raise SystemExit(f'kb-discord: {path}: HTTP {e.code} {e.read().decode()[:300]}')
    raise SystemExit('kb-discord: rate limited too often, stopped')


def main():
    args = sys.argv[1:]
    if not args or not args[0].isdigit():
        raise SystemExit(__doc__)
    channel = args[0]
    dry = '--dry' in args
    sections = ORDER
    if '--section' in args:
        sections = [x.strip() for x in args[args.index('--section') + 1].split(',') if x.strip()]
    state_path = (args[args.index('--state') + 1] if '--state' in args
                  else os.path.join(os.path.expanduser('~'), '.cache', 'domainos', f'kb-discord-{channel}.json'))
    state = json.load(open(state_path, encoding='utf-8')) if os.path.exists(state_path) else {}
    todo = [x for x in sections if x not in state]
    if dry:
        print(f'kb-discord --dry: {len(todo)} section thread(s) for forum {channel}')
        for sec in todo:
            msgs = section_messages(sec)
            print(f'--- thread: {TITLES.get(sec, sec)} ({len(msgs)} messages)')
            for mm in msgs:
                print('   ', sum(len(c['content']) for c in mm['components'][0]['components'] if c['type'] == 10), 'characters')
        return
    token = os.environ.get('DISCORD_BOT_TOKEN', '')
    if not token:
        raise SystemExit('kb-discord: set DISCORD_BOT_TOKEN (or use --dry)')
    os.makedirs(os.path.dirname(state_path), exist_ok=True)
    for sec in todo:
        msgs = section_messages(sec)
        t = call(token, 'POST', f'/channels/{channel}/threads', {'name': TITLES.get(sec, sec), 'message': msgs[0]})
        for mm in msgs[1:]:
            call(token, 'POST', f'/channels/{t["id"]}/messages', mm)
            time.sleep(1.2)
        state[sec] = t['id']
        json.dump(state, open(state_path, 'w', encoding='utf-8'), indent=1)
        print(f'posted {sec} -> thread {t["id"]} ({len(msgs)} messages)')
        time.sleep(1.5)


if __name__ == '__main__':
    main()
