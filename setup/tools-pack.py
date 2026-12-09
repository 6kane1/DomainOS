#!/usr/bin/env python3
"""Packs the playbook folder (the files git tracks, plus setup-plan.json and expected.json the build writes) into the
payload Domain OS Setup carries: "DOSPAY1\\0", u32 count, per file u16 path length, UTF-8 path with '/', u64 size,
bytes; then the SHA-256 of everything before it. Usage: tools-pack.py <repo root> <out file>"""
import hashlib, os, struct, subprocess, sys
root, out = sys.argv[1], sys.argv[2]
pb = os.path.join(root, 'playbook')
files = subprocess.run(['git', '-C', root, 'ls-files', '-z', 'playbook'], capture_output=True, check=True).stdout.decode().split('\0')
files = sorted({f[len('playbook/'):] for f in files if f} | {'Executables/setup-plan.json', 'Executables/expected.json'})
files = [f for f in files if os.path.isfile(os.path.join(pb, f)) and not f.startswith('Executables/DomainDock')]
buf = bytearray(b'DOSPAY1\0' + struct.pack('<I', len(files)))
for f in files:
    p = f.encode()
    data = open(os.path.join(pb, f), 'rb').read()
    buf += struct.pack('<H', len(p)) + p + struct.pack('<Q', len(data)) + data
buf += hashlib.sha256(buf).digest()
open(out, 'wb').write(buf)
print(f'payload: {len(files)} files, {len(buf) / 1048576:.1f} MB')
