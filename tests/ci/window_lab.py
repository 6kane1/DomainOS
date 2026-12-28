#!/usr/bin/env python3
"""
Everything the window test of Domain OS Setup needs, made on Linux before it runs (setup.yml, job "build"):

    window_lab.py <out folder>        (after toolbox/build.sh: playbook/Executables/DomainScheduler.exe must be there)

  DomainOS-Setup.exe      this branch's Setup, built with DOS_UITRACE (tells the test what is on the screen)
  files/next.exe          the same with Setup version 99.0.0, for the update of Setup itself
  api/1                   a Domain OS package numbered 99.0.0, sealed with a throwaway tester key: "a new test version"
  *.signed                update lists, signed with a throwaway key only these two test builds accept
  lab.json                the keys and versions for window_test.py
Nothing here can reach a user: no real key is used, and the released Setup is built without DOS_UITRACE.
"""
import base64, hashlib, json, os, re, shutil, subprocess, sys, tempfile

from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.ciphers.aead import AESGCM

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.abspath(sys.argv[1])
NEXT = '99.0.0'

key = ec.generate_private_key(ec.SECP256R1())
pub = base64.b64encode(key.public_key().public_bytes(serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo)).decode()
tester = os.urandom(32)


def dost(k):
    return 'DOST-' + '-'.join(re.findall('.{1,4}', base64.b32encode(k).decode().rstrip('=')))


def seal(data):
    n = os.urandom(12)
    c = AESGCM(tester).encrypt(n, data, None)
    return b'DOSE1' + n + c[-16:] + c[:-16]


def signed(name, data):
    sig = base64.b64encode(key.sign(data, ec.ECDSA(hashes.SHA256())))
    open(os.path.join(OUT, name + '.signed'), 'wb').write(sig + b'\n' + data)


def build(root):
    env = dict(os.environ, DOS_CXXFLAGS=f'-DDOS_UITRACE -DDOS_LABKEY="{pub}"')
    subprocess.run(['bash', os.path.join(root, 'setup', 'build.sh')], env=env, check=True, stdout=subprocess.DEVNULL)


def main():
    for d in ('files', 'api'):
        os.makedirs(os.path.join(OUT, d), exist_ok=True)
    conf = open(os.path.join(ROOT, 'playbook', 'playbook.conf'), encoding='utf-8-sig').read()
    base = re.search(r'<Version>(.*?)</Version>', conf).group(1)
    setup = open(os.path.join(ROOT, 'setup', 'VERSION')).read().strip()
    # a copy: the version numbers change there, and the outputs of the release build stay as they are
    with tempfile.TemporaryDirectory() as t:
        for d in ('playbook', 'tools', 'setup', 'toolbox/app', 'tests/data'):
            if os.path.isdir(os.path.join(ROOT, d)):
                shutil.copytree(os.path.join(ROOT, d), os.path.join(t, d), ignore=shutil.ignore_patterns('target', '__pycache__'))
        shutil.rmtree(os.path.join(t, 'setup', 'out'), ignore_errors=True)
        build(t)
        shutil.copy(os.path.join(t, 'setup/out/DomainOS-Setup.exe'), OUT)
        # Setup itself, newer
        open(os.path.join(t, 'setup', 'VERSION'), 'w').write(NEXT + '\n')
        build(t)
        shutil.copy(os.path.join(t, 'setup/out/DomainOS-Setup.exe'), os.path.join(OUT, 'files', 'next.exe'))
        # the next Domain OS
        p = os.path.join(t, 'playbook', 'playbook.conf')
        c = open(p, encoding='utf-8-sig').read()
        c = c.replace(f'<Title>Domain OS {base}</Title>', f'<Title>Domain OS {NEXT}</Title>').replace(f'<Version>{base}</Version>', f'<Version>{NEXT}</Version>')
        assert c.count(NEXT) == 2
        open(p, 'w', encoding='utf-8').write(c)
        for g in ('gen-expected.py', 'gen-setup.py'):
            subprocess.run([sys.executable, os.path.join(t, 'tools', g)], check=True, stdout=subprocess.DEVNULL)
        pkg = os.path.join(t, 'next.pkg')
        subprocess.run([sys.executable, os.path.join(t, 'setup', 'tools-pack.py'), t, pkg], check=True)
        sealed = seal(open(pkg, 'rb').read())
        builds = json.load(open(os.path.join(t, 'playbook/Executables/setup-plan.json'), encoding='utf-8-sig')).get('builds', [])
    open(os.path.join(OUT, 'api', '1'), 'wb').write(sealed)
    exe = open(os.path.join(OUT, 'files', 'next.exe'), 'rb').read()

    pk = {'version': NEXT, 'sealed': True, 'url': 'http://127.0.0.1:8765/api/1', 'token': 'lab_token_0000000000', 'sha256': hashlib.sha256(sealed).hexdigest(),
          'size': len(sealed), 'builds': builds, 'notes_en': 'Lab: the note of the test version.', 'notes_ru': 'Проба: заметка тестовой версии.'}
    se = {'version': base, 'setup_version': NEXT, 'url': 'http://127.0.0.1:8765/files/next.exe', 'sha256': hashlib.sha256(exe).hexdigest(), 'size': len(exe),
          'notes_en': 'Lab: the note of the new Setup.', 'notes_ru': 'Проба: заметка нового Setup.'}
    signed('stable', json.dumps({'lab': 1}).encode())
    signed('stable-setup', json.dumps({'setup': se}, ensure_ascii=False).encode())
    signed('test', seal(json.dumps({'domainos': pk}, ensure_ascii=False).encode()))
    signed('test-damaged', seal(json.dumps({'domainos': dict(pk, sha256='0' * 64)}, ensure_ascii=False).encode()))
    json.dump({'base': base, 'setup': setup, 'next': NEXT, 'key': dost(tester), 'wrong': dost(os.urandom(32))}, open(os.path.join(OUT, 'lab.json'), 'w'))
    print('window lab:', OUT, 'Domain OS', base, '->', NEXT, '| Setup', setup, '->', NEXT)


if __name__ == '__main__':
    main()
