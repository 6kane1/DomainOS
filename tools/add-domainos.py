#!/usr/bin/env python3
"""
Puts a Domain OS package into an update list: the "domainos" entry, read by Domain OS Setup 2.0.0+ (next to "setup",
"toolbox" and "playbook"). The package is the payload setup/build.sh packs into the exe, written next to it as
setup/out/domainos-<version>.pkg; the version is read from the package itself.

  add-domainos.py <pkg> --stable --site <gh-pages checkout> [--tag <release tag>] [--upload] [--notes-en T] [--notes-ru T] [--force]
  add-domainos.py <pkg> --test <release tag in DomainOS-test> --site <gh-pages checkout> [--notes-en T] [--notes-ru T]

--stable: the package is a file of the public release v<version> (or --tag, e.g. setup-v2.1.0) of 6kane1/DomainOS
          (--upload puts it there with gh);
          update/stable-native.json gets "domainos" {version, url, sha256, size, notes_en, notes_ru, builds} and is
          signed again. A version below the one already in the list is refused without --force.
--test:   the package is sealed with the tester key (domainos-<version>.bin) and uploaded to that pre-release of the
          PRIVATE 6kane1/DomainOS-test; update/test-native.bin gets a sealed "domainos" entry (GitHub API url + the
          read-only download token), is sealed again and signed.
Both: the "setup" entry of that list, when it is Domain OS Setup 2.0.0+ (setup_version), gets "version" = this Domain OS
version, so Toolbox 2.1.2 (which reads "setup".version as the Domain OS update) and Setup 1.x offer it; Setup 2.0.0
reads only "setup_version" for its own update. A "setup" entry of an older Setup is left alone (a warning).
"builds": the Windows builds of the package's setup-plan.json (Setup's PC check uses them before the download).
Notes: one point per line, "title: text". The token and the key are never printed. Then commit and push the site.
"""
import hashlib, importlib.util, json, os, struct, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SETUP_WITH_PACKAGES = '2.0.0'   # the first Domain OS Setup that reads "domainos"


def ver(v):
    return tuple(int(x) if x.isdigit() else 0 for x in str(v).split('-')[0].split('.'))


def read_package(data: bytes):
    """The files of a package (tools-pack.py format): {path: bytes}. Raises ValueError for a damaged one."""
    if data[:8] != b'DOSPAY1\0' or len(data) < 12 + 32:
        raise ValueError('not a Domain OS package (DOSPAY1)')
    if hashlib.sha256(data[:-32]).digest() != data[-32:]:
        raise ValueError('the package is damaged (its SHA-256 does not match)')
    at, end = 8, len(data) - 32
    (count,) = struct.unpack_from('<I', data, at); at += 4
    files = {}
    for _ in range(count):
        (n,) = struct.unpack_from('<H', data, at); at += 2
        path = data[at:at + n].decode(); at += n
        (size,) = struct.unpack_from('<Q', data, at); at += 8
        if at + size > end or not path or path.startswith('/') or '..' in path or ':' in path or '\\' in path:
            raise ValueError('bad entry in the package: ' + path)
        files[path] = data[at:at + size]; at += size
    return files


def package_info(data: bytes):
    """(version, builds) from the package's Executables/setup-plan.json."""
    files = read_package(data)
    plan = json.loads(files['Executables/setup-plan.json'].decode('utf-8-sig'))
    v = str(plan.get('version', ''))
    if not v or not all(x.isdigit() for x in v.split('.')):
        raise ValueError(f'setup-plan.json names no plain version ("{v}")')
    return v, [str(b) for b in plan.get('builds', []) if str(b).isdigit()]


def bump_setup(feed: dict, version: str):
    """The "setup" entry follows the newest Domain OS of the list when it is a Setup that loads packages. Returns a note."""
    s = feed.get('setup')
    if not isinstance(s, dict):
        return 'no "setup" entry in this list (Toolbox 2.1.2 offers Domain OS only through it: add Setup with add-setup.py)'
    if ver(s.get('setup_version', '0')) < ver(SETUP_WITH_PACKAGES):
        return (f'"setup" is Domain OS Setup {s.get("setup_version") or "?"} (no packages): left at Domain OS {s.get("version")}; '
                f'publish Setup {SETUP_WITH_PACKAGES}+ with add-setup.py so Toolbox 2.1.2 offers {version}')
    if ver(version) > ver(s.get('version', '0')):
        s['version'] = version
        return f'"setup".version -> {version} (Setup {s.get("setup_version")} loads the package)'
    return f'"setup".version stays {s.get("version")}'


def arg(name, default=None):
    return sys.argv[sys.argv.index(name) + 1] if name in sys.argv else default


def main():
    spec = importlib.util.spec_from_file_location('ptb', os.path.join(HERE, 'publish-test-build.py'))
    ptb = importlib.util.module_from_spec(spec); spec.loader.exec_module(ptb)
    from cryptography.hazmat.primitives.ciphers.aead import AESGCM

    pkg = sys.argv[1]
    site = arg('--site')
    if not site or not os.path.isdir(os.path.join(site, 'update')): sys.exit('--site <gh-pages checkout> is needed')
    data = open(pkg, 'rb').read()
    try:
        version, builds = package_info(data)
    except (ValueError, KeyError) as e:
        sys.exit(f'{pkg}: {e}')
    name = f'domainos-{version}.pkg'
    if os.path.basename(pkg) != name: sys.exit(f'the file must be named {name} (the version inside is {version})')
    en = arg('--notes-en', f'Domain OS {version}: see the changelog on the site.')
    ru = arg('--notes-ru', f'Domain OS {version}: список изменений на сайте.')
    if '--stable' in sys.argv:
        tag = arg('--tag', f'v{version}')   # setup-release.yml puts the package next to Setup: --tag setup-v2.1.0
        path = os.path.join(site, 'update', 'stable-native.json')
        feed = json.load(open(path, encoding='utf-8'))
        old = (feed.get('domainos') or {}).get('version')
        if old and ver(version) < ver(old) and '--force' not in sys.argv:
            sys.exit(f'the stable list has Domain OS {old}; {version} is older (--force to put it anyway)')
        if '--upload' in sys.argv:
            subprocess.run(['gh', 'release', 'upload', tag, pkg, '-R', '6kane1/DomainOS', '--clobber'], check=True)
        feed['domainos'] = {'version': version, 'url': f'https://github.com/6kane1/DomainOS/releases/download/{tag}/{name}',
                            'sha256': hashlib.sha256(data).hexdigest(), 'size': len(data), 'notes_en': en, 'notes_ru': ru, 'builds': builds}
        note = bump_setup(feed, version)
        json.dump(feed, open(path, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        subprocess.run([ptb.SIGN, path], check=True)
        print('stable list: domainos', version, 'sha256', feed['domainos']['sha256'], '|', note)
        return
    tag = arg('--test')
    if not tag: sys.exit('--stable or --test <tag>')
    key = ptb.tester_key()
    path = os.path.join(site, 'update', 'test-native.bin')
    if os.path.exists(path):
        raw = open(path, 'rb').read()
        assert raw[:5] == ptb.MAGIC
        feed = json.loads(AESGCM(key).decrypt(raw[5:17], raw[33:] + raw[17:33], None))
    else:
        feed = {}
    token = open(ptb.TOKENFILE).read().strip()
    if not token.startswith('github_pat_'): sys.exit('test-download-token.txt must hold a fine-grained token (github_pat_...)')
    tmp = tempfile.mkdtemp(prefix='dos-pkg-')
    binf = os.path.join(tmp, f'domainos-{version}.bin')
    open(binf, 'wb').write(ptb.seal(data, key))
    subprocess.run(['gh', 'release', 'upload', tag, binf, '-R', ptb.REPO, '--clobber'], check=True)
    aid = subprocess.run(['gh', 'api', f'repos/{ptb.REPO}/releases/tags/{tag}', '--jq',
                          f'.assets[] | select(.name=="{os.path.basename(binf)}") | .id'], check=True, capture_output=True, text=True).stdout.strip()
    if not aid.isdigit(): sys.exit('asset id not found')
    feed['domainos'] = {'version': version, 'sealed': True, 'url': f'https://api.github.com/repos/{ptb.REPO}/releases/assets/{aid}',
                        'token': token, 'sha256': hashlib.sha256(open(binf, 'rb').read()).hexdigest(), 'size': os.path.getsize(binf),
                        'notes_en': en, 'notes_ru': ru, 'builds': builds}
    note = bump_setup(feed, version)
    open(path, 'wb').write(ptb.seal(json.dumps(feed, ensure_ascii=False).encode(), key))
    subprocess.run([ptb.SIGN, path], check=True)
    os.remove(binf)
    print('test list now: toolbox', (feed.get('toolbox') or {}).get('version'), '| domainos', version,
          '| setup', (feed.get('setup') or {}).get('setup_version'), '|', note)


if __name__ == '__main__':
    main()
