#!/usr/bin/env python3
"""
Puts Domain OS Setup into an update list, next to "toolbox", "domainos" and "playbook". Setup 2.0.0+ reads the
"setup" entry only for its own (rare) update, by "setup_version"; Toolbox 2.1.2 and Setup 1.x read its "version" as the
Domain OS update and start this Setup, which then loads the newest Domain OS package of the channel.

  add-setup.py <exe> <Domain OS version> --stable --site <gh-pages checkout> [--tag <release tag>] [--upload] [--notes-en T] [--notes-ru T]
  add-setup.py <exe> <Domain OS version> --test <release tag in DomainOS-test> --site <gh-pages checkout> [--notes-en T] [--notes-ru T]

--stable: the exe is a file of the public release v<version> (or --tag, e.g. setup-v2.0.2) of 6kane1/DomainOS;
          update/stable-native.json gets "setup" {version, url, sha256, size, notes_*} and is signed again.
--test:   the exe is sealed with the tester key (setup-<version>.bin) and uploaded to that pre-release of the PRIVATE
          6kane1/DomainOS-test; update/test-native.bin gets a sealed "setup" entry (GitHub API url + the read-only
          download token), is sealed again and signed. Setup offers it only with a saved tester key (Toolbox's setting).
The entry's "version" is the newest Domain OS this Setup gets on that channel: the version inside, or the list's
"domainos" version when that is newer and the Setup is 2.0.0+ (tools/add-domainos.py keeps it there later).
"setup_version" is Setup's own (setup/VERSION, or --setup-version X). The file is DomainOS-Setup.exe, without a number.
Notes: one point per line, "title: text". The token and the key are never printed. Then commit and push the site.
"""
import hashlib, importlib.util, json, os, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location('ptb', os.path.join(HERE, 'publish-test-build.py'))
ptb = importlib.util.module_from_spec(spec); spec.loader.exec_module(ptb)
spec = importlib.util.spec_from_file_location('adddos', os.path.join(HERE, 'add-domainos.py'))
adddos = importlib.util.module_from_spec(spec); spec.loader.exec_module(adddos)
from cryptography.hazmat.primitives.ciphers.aead import AESGCM


def arg(name, default=None):
    return sys.argv[sys.argv.index(name) + 1] if name in sys.argv else default


def unseal(raw: bytes, key: bytes) -> bytes:
    assert raw[:5] == ptb.MAGIC
    return AESGCM(key).decrypt(raw[5:17], raw[33:] + raw[17:33], None)


def entry_version(feed, version, sver):
    """What "setup".version says: the Domain OS inside, or the list's newer package when this Setup loads packages."""
    pkg = (feed.get('domainos') or {}).get('version')
    if pkg and adddos.ver(sver) >= adddos.ver(adddos.SETUP_WITH_PACKAGES) and adddos.ver(pkg) > adddos.ver(version):
        return pkg
    return version


def main():
    exe, version = sys.argv[1], sys.argv[2]
    site = arg('--site')
    if not site or not os.path.isdir(os.path.join(site, 'update')): sys.exit('--site <gh-pages checkout> is needed')
    sver = arg('--setup-version') or open(os.path.join(HERE, '..', 'setup', 'VERSION')).read().strip()
    data = open(exe, 'rb').read()
    if data[:2] != b'MZ': sys.exit('not a program: ' + exe)
    en = arg('--notes-en', f'Domain OS {version}: see the changelog on the site.')
    ru = arg('--notes-ru', f'Domain OS {version}: список изменений на сайте.')
    if '--stable' in sys.argv:
        name = 'DomainOS-Setup.exe'
        tag = arg('--tag', f'v{version}')   # a Setup released on its own: --tag setup-v2.0.2
        if os.path.basename(exe) != name: sys.exit(f'the file must be named {name}')
        if '--upload' in sys.argv:
            subprocess.run(['gh', 'release', 'upload', tag, exe, '-R', '6kane1/DomainOS', '--clobber'], check=True)
        path = os.path.join(site, 'update', 'stable-native.json')
        feed = json.load(open(path, encoding='utf-8'))
        feed['setup'] = {'version': entry_version(feed, version, sver), 'setup_version': sver, 'url': f'https://github.com/6kane1/DomainOS/releases/download/{tag}/{name}',
                         'sha256': hashlib.sha256(data).hexdigest(), 'size': len(data), 'notes_en': en, 'notes_ru': ru}
        json.dump(feed, open(path, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        subprocess.run([ptb.SIGN, path], check=True)
        print('stable feed: setup', sver, 'with Domain OS', version, '| entry version', feed['setup']['version'], '| sha256', feed['setup']['sha256'])
        return
    tag = arg('--test')
    if not tag: sys.exit('--stable or --test <tag>')
    key = ptb.tester_key()
    path = os.path.join(site, 'update', 'test-native.bin')
    feed = json.loads(unseal(open(path, 'rb').read(), key)) if os.path.exists(path) else {}
    token = open(ptb.TOKENFILE).read().strip()
    tmp = tempfile.mkdtemp(prefix='dos-setup-')
    binf = os.path.join(tmp, f'setup-{version}.bin')
    open(binf, 'wb').write(ptb.seal(data, key))
    subprocess.run(['gh', 'release', 'upload', tag, binf, '-R', ptb.REPO, '--clobber'], check=True)
    aid = subprocess.run(['gh', 'api', f'repos/{ptb.REPO}/releases/tags/{tag}', '--jq',
                          f'.assets[] | select(.name=="{os.path.basename(binf)}") | .id'], check=True, capture_output=True, text=True).stdout.strip()
    if not aid.isdigit(): sys.exit('asset id not found')
    feed['setup'] = {'version': entry_version(feed, version, sver), 'setup_version': sver, 'sealed': True, 'url': f'https://api.github.com/repos/{ptb.REPO}/releases/assets/{aid}',
                     'token': token, 'sha256': hashlib.sha256(open(binf, 'rb').read()).hexdigest(), 'size': os.path.getsize(binf),
                     'notes_en': en, 'notes_ru': ru}
    open(path, 'wb').write(ptb.seal(json.dumps(feed, ensure_ascii=False).encode(), key))
    subprocess.run([ptb.SIGN, path], check=True)
    print('test feed now: toolbox', (feed.get('toolbox') or {}).get('version'), '| playbook', (feed.get('playbook') or {}).get('version'), '| setup', sver, 'with Domain OS', version)


if __name__ == '__main__':
    main()
