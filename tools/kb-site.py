#!/usr/bin/env python3
"""Domain OS - renders the knowledge base (docs/kb) into static pages in the site's own look.

    python3 tools/kb-site.py [--out DIR] [--site DIR]

--out   where the pages go (default: ../kb-preview next to the repository, i.e. /home/.../domainos-work/kb-preview).
        The folder is laid out like the site root: <out>/kb/<section>/<id>.html (English) and
        <out>/ru/kb/<section>/<id>.html (Russian), plus <out>/kb/kb.css, kb.js, search-en.json, search-ru.json.
--site  a checkout of the site (gh-pages). Read only: site.css, the fonts and the favicons are COPIED from it into
        <out>, so the preview looks like the site. Without it the pages still link ../../site.css (the site's own
        file when the kb folder is placed in the site root).

One URL per article: /kb/<section>/<id>.html, /ru/kb/<section>/<id>.html; /kb/index.html is the map. Each page has the
site header and footer (as on the guide pages), a section sidebar, breadcrumbs, prev/next and a search box. The site's
Content-Security-Policy allows scripts by hash or from the site itself: the pages carry no inline script, kb/kb.js is
the one script (listed in the policy as 'self'), and kb/search-*.json is the static index it reads.

Markdown subset (what the KB files use): ## / ### headings, paragraphs, "- " and "1. " lists, pipe tables, fenced code,
`code`, **bold**, *italic*, [text](url) and [text](kb:section/id) links. The output is deterministic.
"""
import html
import json
import os
import re
import shutil
import sys

import yaml

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KB = os.path.join(ROOT, 'docs', 'kb')
DEFAULT_OUT = os.path.join(os.path.dirname(ROOT), 'kb-preview')
DEFAULT_SITE = os.path.join(os.path.dirname(ROOT), 'ghp')
SITE_URL = 'https://6kane1.github.io/DomainOS/'
LANGS = ('en', 'ru')
SECTIONS = ['start', 'guides', 'reference', 'toolbox', 'check', 'research', 'versions']
SEC_TITLE = {
    'start': ('Getting started', 'Начало'), 'guides': ('Guides', 'Гайды'),
    'reference': ('Reference of changes', 'Справочник изменений'), 'toolbox': ('Toolbox tools', 'Инструменты Toolbox'),
    'check': ('Check results', 'Результаты проверки'), 'research': ('Research', 'Исследования'),
    'versions': ('Versions', 'Версии'),
}
SEC_LEAD = {
    'start': ('What Domain OS is, which PC, install, first steps, update and undo.', 'Что такое Domain OS, для какого ПК, установка, первые шаги, обновление и откат.'),
    'guides': ('How-to articles: stutters, 1% low, DPC latency, interrupts, measuring yourself.', 'Практические статьи: фризы, 1% low, задержки DPC, прерывания, как измерять самому.'),
    'research': ('One article per study: question, method, numbers, verdict, limits.', 'Одна статья на исследование: вопрос, метод, цифры, вывод, ограничения.'),
    'reference': ('', ''), 'toolbox': ('', ''), 'check': ('', ''), 'versions': ('', ''),
}
REF_AREAS = ['privacy', 'services', 'updates', 'gaming', 'interface', 'apps', 'power', 'tools']
UI = {
    'en': {'kb': 'Knowledge base', 'search': 'Search the knowledge base', 'prev': 'Previous', 'next': 'Next',
           'sections': 'Sections', 'onpage': 'In this section', 'sources': 'Sources', 'none': 'Nothing found',
           'generated': 'Generated from the source code by tools/gen-kb.py.', 'theme': 'Dark theme', 'home': 'Home',
           'map': 'The map of the knowledge base: every section and what is in it.', 'articles': 'articles',
           'download': 'Download', 'other': 'Русский'},
    'ru': {'kb': 'База знаний', 'search': 'Поиск по базе знаний', 'prev': 'Назад', 'next': 'Дальше',
           'sections': 'Разделы', 'onpage': 'В этом разделе', 'sources': 'Источники', 'none': 'Ничего не найдено',
           'generated': 'Создано из исходного кода скриптом tools/gen-kb.py.', 'theme': 'Тёмная тема', 'home': 'Главная',
           'map': 'Карта базы знаний: все разделы и что в них.', 'articles': 'статей',
           'download': 'Скачать', 'other': 'English'},
}
NAV = {
    'en': [('index.html', 'Home'), ('install.html', 'Install'), ('changes.html', 'What changes'), ('scheduler.html', 'Toolbox'),
           ('support.html', 'Services'), ('reviews.html', 'Reviews'), ('docs.html', 'Documentation')],
    'ru': [('index.html', 'Главная'), ('install.html', 'Установка'), ('changes.html', 'Что меняется'), ('scheduler.html', 'Toolbox'),
           ('support.html', 'Услуги'), ('reviews.html', 'Отзывы'), ('docs.html', 'Документация')],
}
BRAND_SVG = ('<svg viewBox="0 0 18 18" fill="none" stroke="currentColor" stroke-width="1.5" aria-hidden="true"><g transform="rotate(45 9 9)">'
             '<rect x="3.2" y="3.2" width="4.6" height="4.6"/><rect x="10.2" y="3.2" width="4.6" height="4.6" fill="currentColor" stroke="none"/>'
             '<rect x="3.2" y="10.2" width="4.6" height="4.6"/><rect x="10.2" y="10.2" width="4.6" height="4.6"/></g></svg>')
CSP = ("default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; media-src 'self'; "
       "font-src 'self'; connect-src 'self'; object-src 'none'; base-uri 'self'; form-action 'none'")

# ------------------------------------------------------------------------------------------------------------ articles


def read_article(path):
    with open(path, encoding='utf-8') as f:
        text = f.read()
    m = re.match(r'^---\n(.*?)\n---\n?(.*)$', text, re.S)
    if not m:
        raise SystemExit(f'kb-site: {path}: no front matter')
    meta = yaml.safe_load(m.group(1)) or {}
    for k in ('id', 'title', 'section'):
        if k not in meta:
            raise SystemExit(f'kb-site: {path}: front matter without {k}')
    meta['id'] = str(meta['id'])
    meta['order'] = int(meta.get('order', 0) or 0)
    meta['area'] = str(meta.get('area') or '')
    meta['summary'] = str(meta.get('summary') or '')
    src = meta.get('sources') or []
    meta['sources'] = [str(x) for x in (src if isinstance(src, list) else [src])]
    meta['body'] = m.group(2)
    return meta


def load(lang):
    arts = {}
    base = os.path.join(KB, lang)
    for dirpath, _, files in os.walk(base):
        for fn in sorted(files):
            if not fn.endswith('.md'):
                continue
            a = read_article(os.path.join(dirpath, fn))
            sec = a['section']
            if sec not in SECTIONS:
                raise SystemExit(f'kb-site: {fn}: unknown section {sec}')
            key = (sec, a['id'])
            if key in arts:
                raise SystemExit(f'kb-site: {lang}: two articles {sec}/{a["id"]}')
            arts[key] = a
    # a section without its own index page gets one: the list of its articles
    L = 0 if lang == 'en' else 1
    for sec in SECTIONS:
        items = sorted([a for (s2, _), a in arts.items() if s2 == sec], key=sort_key)
        if not items or (sec, 'index') in arts:
            continue
        body = '\n'.join(f'- [{a["title"]}](kb:{sec}/{a["id"]}): {a["summary"]}' for a in items)
        arts[(sec, 'index')] = {'id': 'index', 'title': SEC_TITLE[sec][L], 'section': sec, 'order': 0, 'area': '',
                                'summary': SEC_LEAD[sec][L], 'sources': [], 'body': body + '\n'}
    return arts


def sort_key(a):
    sec = a['section']
    area_rank = 0
    if sec == 'reference':
        area_rank = REF_AREAS.index(a['area']) + 1 if a['area'] in REF_AREAS else 99
        if a['id'] == 'index':
            area_rank = 0
        # an area page comes first inside its area
        return (area_rank, 0 if a['id'] in REF_AREAS else 1, a['order'], a['id'])
    return (0 if a['id'] == 'index' else 1, a['order'], a['id'])


# ------------------------------------------------------------------------------------------------------------ markdown


def inline(s, link):
    codes = []

    def keep_code(m):
        codes.append('<code>' + html.escape(m.group(1), quote=False) + '</code>')
        return f'\x00{len(codes) - 1}\x00'
    s = re.sub(r'`([^`]+)`', keep_code, s)
    links = []

    def keep_link(m):
        text, url = m.group(1), m.group(2).strip()
        href = link(url)
        ext = ' rel="noopener"' if href.startswith('http') else ''
        links.append(f'<a href="{html.escape(href)}"{ext}>' + inline_plain(text, codes) + '</a>')
        return f'\x01{len(links) - 1}\x01'
    s = re.sub(r'\[([^\]]+)\]\(([^)\s]+)\)', keep_link, s)
    s = inline_plain(s, codes)
    s = re.sub(r'\x01(\d+)\x01', lambda m: links[int(m.group(1))], s)
    return s


def inline_plain(s, codes):
    s = html.escape(s, quote=False)
    s = re.sub(r'\*\*(.+?)\*\*', r'<b>\1</b>', s)
    s = re.sub(r'(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?![\w*])', r'<i>\1</i>', s)
    s = re.sub(r'\x00(\d+)\x00', lambda m: codes[int(m.group(1))], s)
    return s


def split_row(line):
    line = line.strip()
    if line.startswith('|'):
        line = line[1:]
    if line.endswith('|') and not line.endswith('\\|'):
        line = line[:-1]
    cells = re.split(r'(?<!\\)\|', line)
    return [c.strip().replace('\\|', '|') for c in cells]


def markdown(text, link):
    lines = text.replace('\r\n', '\n').split('\n')
    out = []
    i = 0
    para = []
    heads = []

    def flush():
        if para:
            joined = '\n'.join(para)
            parts = re.split(r'  \n', joined)
            out.append('<p>' + '<br>'.join(inline(p.replace('\n', ' '), link) for p in parts) + '</p>')
            para.clear()
    while i < len(lines):
        line = lines[i]
        s = line.strip()
        if s.startswith('```'):
            flush()
            i += 1
            buf = []
            while i < len(lines) and not lines[i].strip().startswith('```'):
                buf.append(lines[i])
                i += 1
            out.append('<pre><code>' + html.escape('\n'.join(buf), quote=False) + '</code></pre>')
            i += 1
            continue
        m = re.match(r'^(#{1,4})\s+(.*)$', s)
        if m:
            flush()
            lvl = max(2, len(m.group(1)))
            txt = m.group(2).strip()
            hid = re.sub(r'[^\w-]+', '-', txt.lower(), flags=re.U).strip('-')[:60] or f'h{len(heads)}'
            n = 2
            base = hid
            while hid in [h[0] for h in heads]:
                hid = f'{base}-{n}'
                n += 1
            heads.append((hid, txt, lvl))
            out.append(f'<h{lvl} id="{html.escape(hid)}">{inline(txt, link)}</h{lvl}>')
            i += 1
            continue
        if s.startswith('|') and i + 1 < len(lines) and re.match(r'^\|?\s*:?-{2,}', lines[i + 1].strip()):
            flush()
            hdr = split_row(s)
            i += 2
            rows = []
            while i < len(lines) and lines[i].strip().startswith('|'):
                rows.append(split_row(lines[i]))
                i += 1
            t = ['<div class="kb-tbl"><table><thead><tr>' + ''.join(f'<th>{inline(c, link)}</th>' for c in hdr) + '</tr></thead><tbody>']
            for r in rows:
                t.append('<tr>' + ''.join(f'<td>{inline(c, link)}</td>' for c in r) + '</tr>')
            t.append('</tbody></table></div>')
            out.append(''.join(t))
            continue
        lm = re.match(r'^(\s*)([-*]|\d+[.)])\s+(.*)$', line)
        if lm and not s.startswith('**') or (lm and re.match(r'^\s*[-*]\s', line)):
            flush()
            ordered = lm.group(2)[0].isdigit()
            tag = 'ol' if ordered else 'ul'
            items = []
            while i < len(lines):
                lm2 = re.match(r'^(\s*)([-*]|\d+[.)])\s+(.*)$', lines[i])
                if lm2 and (lm2.group(2)[0].isdigit()) == ordered and len(lm2.group(1)) <= len(lm.group(1)):
                    items.append([lm2.group(3)])
                    i += 1
                elif lm2 and items:          # a nested item: kept as a line of the item above
                    items[-1].append('- ' + lm2.group(3))
                    i += 1
                elif lines[i].startswith((' ', '\t')) and lines[i].strip() and items:
                    items[-1].append(lines[i].strip())
                    i += 1
                else:
                    break
            lis = []
            for it in items:
                first = inline(it[0], link)
                rest = [x for x in it[1:]]
                sub = [x[2:] for x in rest if x.startswith('- ')]
                cont = [x for x in rest if not x.startswith('- ')]
                body = first + ((' ' + inline(' '.join(cont), link)) if cont else '')
                if sub:
                    body += '<ul>' + ''.join(f'<li>{inline(x, link)}</li>' for x in sub) + '</ul>'
                lis.append(f'<li>{body}</li>')
            out.append(f'<{tag}>' + ''.join(lis) + f'</{tag}>')
            continue
        if s.startswith('>'):
            flush()
            buf = []
            while i < len(lines) and lines[i].strip().startswith('>'):
                buf.append(lines[i].strip()[1:].strip())
                i += 1
            out.append('<blockquote>' + markdown('\n'.join(buf), link)[0] + '</blockquote>')
            continue
        if not s:
            flush()
            i += 1
            continue
        para.append(line.rstrip('\n') if line.endswith('  ') else s)
        i += 1
    flush()
    return '\n'.join(out), heads


# --------------------------------------------------------------------------------------------------------------- pages


def rel(from_dir, to_path):
    return os.path.relpath(to_path, from_dir).replace(os.sep, '/')


def page_path(lang, sec, aid):
    return (('ru/' if lang == 'ru' else '') + f'kb/{sec}/{aid}.html')


def section_index_id(arts, sec):
    return 'index' if (sec, 'index') in arts else None


def header(lang, cur_dir, other_href):
    ui = UI[lang]
    root = '../../' if lang == 'en' else '../../../'
    site = root + ('ru/' if lang == 'ru' else '')
    nav = ''.join(f'<a href="{site}{h}"' + (' aria-current="page"' if h == 'docs.html' else '') + f'>{t}</a>' for h, t in NAV[lang])
    return f'''<header class="top">
  <div class="bar">
    <a class="brand" href="{site}index.html">{BRAND_SVG}Domain OS</a>
    <span class="status">{html.escape(ui['kb'].upper())}</span>
    <nav class="nav" aria-label="Pages">{nav}</nav>
    <button class="theme" type="button" id="theme" aria-pressed="false"><i aria-hidden="true"></i><span>{ui['theme']}</span></button>
    <a class="lang" href="{html.escape(other_href)}" hreflang="{'ru' if lang == 'en' else 'en'}" lang="{'ru' if lang == 'en' else 'en'}">{'RU' if lang == 'en' else 'EN'}</a>
    <a class="btn main small" href="{site}download.html">{ui['download']}</a>
  </div>
  <i class="progress" aria-hidden="true"></i>
</header>'''


def footer(lang, other_href):
    root = '../../' if lang == 'en' else '../../../'
    site = root + ('ru/' if lang == 'ru' else '')
    if lang == 'ru':
        links = [('scheduler.html', 'Domain OS Toolbox'), ('guides.html', 'Гайды'), ('faq.html', 'Вопросы'), ('undo.html', 'Откат'),
                 ('changelog.html', 'Версии')]
        team = 'Команда: 6kane1 (автор и разработчик) и Zero Unflesh (zero_wake), совладелец Domain OS и владелец AerialOS, внёсший очень большой вклад в проект.'
        src = 'Исходный код'
    else:
        links = [('scheduler.html', 'Domain OS Toolbox'), ('guides.html', 'Guides'), ('faq.html', 'FAQ'), ('undo.html', 'Undo'),
                 ('changelog.html', 'Versions')]
        team = 'Team: 6kane1 (author and developer) and Zero Unflesh (zero_wake), co-owner of Domain OS and owner of AerialOS, who made a very large contribution to this project.'
        src = 'Source code'
    a = ''.join(f'<a href="{site}{h}">{t}</a>' for h, t in links)
    return (f'<footer><div class="wrap"><span>DOMAIN OS · © 2026 · ALL RIGHTS RESERVED</span>{a}'
            f'<a href="https://discord.gg/wBGsV7WEpm" rel="noopener">Discord</a><a href="{html.escape(other_href)}">{UI[lang]["other"]}</a>'
            f'<span>{team}</span><span class="stamp"><a href="https://github.com/6kane1/DomainOS">{src}</a></span></div></footer>')


def head(lang, title, desc, depth_root, canonical):
    ui = UI[lang]
    return f'''<!doctype html>
<html lang="{lang}"><head>
<meta http-equiv="Content-Security-Policy" content="{CSP}"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>{html.escape(title)} | Domain OS {html.escape(ui['kb'])}</title>
<meta name="description" content="{html.escape(desc)}">
<meta name="theme-color" content="#08080A">
<link rel="canonical" href="{html.escape(canonical)}">
<link rel="icon" href="{depth_root}img/favicon.ico" sizes="32x32">
<link rel="icon" type="image/svg+xml" href="{depth_root}img/favicon.svg">
<meta name="referrer" content="strict-origin-when-cross-origin">
<link rel="stylesheet" href="{depth_root}site.css">
<link rel="stylesheet" href="{depth_root}kb/kb.css">
<script src="{depth_root}kb/kb.js"></script>
</head>'''


def build(out, site):
    arts = {lang: load(lang) for lang in LANGS}
    if os.path.isdir(out):
        for sub in ('kb', os.path.join('ru', 'kb')):
            p = os.path.join(out, sub)
            if os.path.isdir(p):
                shutil.rmtree(p)
    os.makedirs(out, exist_ok=True)
    # the site's own look, copied (read only) for the preview
    if site and os.path.isdir(site):
        shutil.copy2(os.path.join(site, 'site.css'), os.path.join(out, 'site.css'))
        for d in ('fonts',):
            if os.path.isdir(os.path.join(site, d)):
                shutil.copytree(os.path.join(site, d), os.path.join(out, d), dirs_exist_ok=True)
        os.makedirs(os.path.join(out, 'img'), exist_ok=True)
        for f in ('favicon.ico', 'favicon.svg'):
            p = os.path.join(site, 'img', f)
            if os.path.exists(p):
                shutil.copy2(p, os.path.join(out, 'img', f))
    kbdir = os.path.join(out, 'kb')
    os.makedirs(kbdir, exist_ok=True)
    here = os.path.dirname(os.path.abspath(__file__))
    for f in ('kb.css', 'kb.js'):
        shutil.copy2(os.path.join(here, 'kb-site', f), os.path.join(kbdir, f))
    count = {}
    for lang in LANGS:
        A = arts[lang]
        other = arts['ru' if lang == 'en' else 'en']
        ui = UI[lang]
        L = 1 if lang == 'en' else 0
        depth_root = '../../' if lang == 'en' else '../../../'
        by_sec = {s: sorted([a for (sec, _), a in A.items() if sec == s], key=sort_key) for s in SECTIONS}
        search = []
        n = 0

        def link_for(from_sec):
            def link(url):
                if url.startswith('kb:'):
                    t = url[3:]
                    frag = ''
                    if '#' in t:
                        t, frag = t.split('#', 1)
                        frag = '#' + frag
                    parts = t.strip('/').split('/')
                    if len(parts) == 1:
                        sec, aid = parts[0], 'index'
                    else:
                        sec, aid = parts[0], parts[-1]
                    if (sec, aid) not in A:
                        print(f'kb-site: {lang}: broken link {url} in section {from_sec}', file=sys.stderr)
                    if sec == from_sec:
                        return f'{aid}.html{frag}'
                    return f'../{sec}/{aid}.html{frag}'
                return url
            return link

        def sidebar(cur_sec, cur):
            items = [f'<div class="kb-search"><input id="kb-q" type="search" placeholder="{ui["search"]}" aria-label="{ui["search"]}" autocomplete="off" data-lang="{lang}" data-root="../"><div id="kb-res" class="kb-res" hidden></div></div>']
            items.append(f'<p class="kb-lbl">{ui["sections"]}</p><ul class="kb-secs">')
            for s in SECTIONS:
                if not by_sec[s]:
                    continue
                first = 'index' if (s, 'index') in A else by_sec[s][0]['id']
                href = f'{first}.html' if s == cur_sec else f'../{s}/{first}.html'
                cur_attr = ' aria-current="true"' if s == cur_sec else ''
                items.append(f'<li><a href="{href}"{cur_attr}>{SEC_TITLE[s][L ^ 1]}</a><span>{len(by_sec[s])}</span>')
                if s == cur_sec:
                    sub = []
                    if s == 'reference':
                        area = cur['area'] if cur else ''
                        for a in by_sec[s]:
                            if a['id'] in REF_AREAS:
                                sub.append((a, a['id'] == area))
                                if a['id'] == area:
                                    for c in by_sec[s]:
                                        if c['area'] == area and c['id'] not in REF_AREAS and c['id'] != 'index':
                                            sub.append((c, 'deep'))
                    else:
                        sub = [(a, False) for a in by_sec[s] if a['id'] != 'index']
                    if sub:
                        items.append('<ul>')
                        for a, mode in sub:
                            cls = ' class="deep"' if mode == 'deep' else ''
                            ca = ' aria-current="page"' if cur and a['id'] == cur['id'] else ''
                            items.append(f'<li{cls}><a href="{a["id"]}.html"{ca}>{html.escape(a["title"])}</a></li>')
                        items.append('</ul>')
                items.append('</li>')
            items.append('</ul>')
            return '<aside class="kb-side" aria-label="' + ui['sections'] + '">' + ''.join(items) + '</aside>'

        for s in SECTIONS:
            seq = by_sec[s]
            for k, a in enumerate(seq):
                path = os.path.join(out, page_path(lang, s, a['id']))
                os.makedirs(os.path.dirname(path), exist_ok=True)
                body, heads = markdown(a['body'], link_for(s))
                other_key = (s, a['id'])
                if other_key in other:
                    other_href = ('../../../' + page_path('en', s, a['id'])) if lang == 'ru' else ('../../' + page_path('ru', s, a['id']))
                else:
                    other_href = ('../../../kb/index.html' if lang == 'ru' else '../../ru/kb/index.html')
                crumbs = [f'<a href="../index.html">{ui["kb"]}</a>']
                if a['id'] != 'index' or s != 'reference':
                    first = 'index' if (s, 'index') in A else seq[0]['id']
                    crumbs.append(f'<a href="{first}.html">{SEC_TITLE[s][L ^ 1]}</a>')
                if s == 'reference' and a['area'] and a['id'] not in REF_AREAS and a['id'] != 'index' and (s, a['area']) in A:
                    crumbs.append(f'<a href="{a["area"]}.html">{html.escape(A[(s, a["area"])]["title"])}</a>')
                crumbs.append(f'<span aria-current="page">{html.escape(a["title"])}</span>')
                prev_a = seq[k - 1] if k > 0 else None
                next_a = seq[k + 1] if k + 1 < len(seq) else None
                pn = '<nav class="kb-pn" aria-label="prev next">'
                pn += (f'<a class="p" href="{prev_a["id"]}.html"><small>{ui["prev"]}</small>{html.escape(prev_a["title"])}</a>' if prev_a else '<span></span>')
                pn += (f'<a class="n" href="{next_a["id"]}.html"><small>{ui["next"]}</small>{html.escape(next_a["title"])}</a>' if next_a else '<span></span>')
                pn += '</nav>'
                srcs = ''
                if a['sources']:
                    srcs = f'<details class="kb-src"><summary>{ui["sources"]}</summary><ul>' + ''.join(
                        f'<li><code>{html.escape(x)}</code></li>' for x in a['sources']) + '</ul>'
                    if a.get('generated'):
                        srcs += f'<p>{ui["generated"]}</p>'
                    srcs += '</details>'
                toc = ''
                h2 = [h for h in heads if h[2] == 2]
                if len(h2) >= 3:
                    toc = '<nav class="kb-toc" aria-label="toc"><p class="kb-lbl">' + ('На странице' if lang == 'ru' else 'On this page') + '</p>' + ''.join(
                        f'<a href="#{html.escape(h[0])}">{html.escape(h[1].replace("`", ""))}</a>' for h in h2) + '</nav>'
                canonical = SITE_URL + page_path(lang, s, a['id'])
                doc = [head(lang, a['title'], a['summary'] or a['title'], depth_root, canonical), '<body>',
                       header(lang, '', other_href), '<main class="kb-wrap">', sidebar(s, a),
                       '<article class="kb-main">', '<nav class="kb-crumbs" aria-label="breadcrumbs">' + ' / '.join(crumbs) + '</nav>',
                       f'<h1>{html.escape(a["title"])}</h1>',
                       (f'<p class="kb-sum">{inline(a["summary"], link_for(s))}</p>' if a['summary'] else ''),
                       toc, body, srcs, pn, '</article></main>', footer(lang, other_href), '</body></html>']
                with open(path, 'w', encoding='utf-8', newline='\n') as f:
                    f.write('\n'.join(x for x in doc if x) + '\n')
                n += 1
                search.append({'t': a['title'], 's': a['summary'], 'u': f'{s}/{a["id"]}.html', 'c': SEC_TITLE[s][L ^ 1],
                               'k': a['id'] + ' ' + a['area']})
        # the map: /kb/index.html
        path = os.path.join(out, ('ru/' if lang == 'ru' else '') + 'kb/index.html')
        root_rel = '../' if lang == 'en' else '../../'
        other_href = '../ru/kb/index.html' if lang == 'en' else '../../kb/index.html'
        rows = []
        for s in SECTIONS:
            if not by_sec[s]:
                continue
            first = 'index' if (s, 'index') in A else by_sec[s][0]['id']
            lead = A[(s, first)]['summary'] if (s, first) in A else ''
            rows.append(f'<li><a href="{s}/{first}.html"><b>{SEC_TITLE[s][L ^ 1]}</b><span>{len(by_sec[s])} {ui["articles"]}</span></a><p>{html.escape(lead)}</p></li>')
        head_html = head(lang, ui['kb'], ui['map'], root_rel, SITE_URL + ('ru/' if lang == 'ru' else '') + 'kb/index.html')
        hdr = header(lang, '', other_href).replace('../../../', '../../').replace('"../../', '"' + root_rel) if lang == 'en' else header(lang, '', other_href).replace('"../../../', '"../../')
        side = sidebar(None, None).replace('href="../', 'href="').replace('data-root="../"', 'data-root=""')
        doc = [head_html, '<body>', hdr, '<main class="kb-wrap">', side, '<article class="kb-main">',
               f'<h1>{ui["kb"]}</h1>', f'<p class="kb-sum">{ui["map"]}</p>', '<ul class="kb-map">' + ''.join(rows) + '</ul>',
               '</article></main>', footer(lang, other_href).replace('"../../../', '"../../').replace('"../../', '"' + root_rel) if lang == 'en' else footer(lang, other_href).replace('"../../../', '"../../'),
               '</body></html>']
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write('\n'.join(doc) + '\n')
        n += 1
        with open(os.path.join(kbdir, f'search-{lang}.json'), 'w', encoding='utf-8', newline='\n') as f:
            json.dump(search, f, ensure_ascii=False, separators=(',', ':'))
        count[lang] = n
    print(f'kb-site: {count["en"]} English and {count["ru"]} Russian pages in {out}')


def main():
    out = DEFAULT_OUT
    site = DEFAULT_SITE
    args = sys.argv[1:]
    if '--out' in args:
        out = os.path.abspath(args[args.index('--out') + 1])
    if '--site' in args:
        site = os.path.abspath(args[args.index('--site') + 1])
    build(out, site)


if __name__ == '__main__':
    main()
