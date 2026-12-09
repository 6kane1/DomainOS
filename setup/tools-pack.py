#!/usr/bin/env python3
"""Packs the playbook folder (every file, like the apbx) into the
payload Domain OS Setup carries: "DOSPAY1\\0", u32 count, per file u16 path length, UTF-8 path with '/', u64 size,
bytes; then the SHA-256 of everything before it. Usage: tools-pack.py <repo root> <out file>"""
import hashlib, os, struct, sys
root, out = sys.argv[1], sys.argv[2]
pb = os.path.join(root, 'playbook')
# Everything in the playbook folder, like the apbx (build.sh: 7zr a ... playbook/.), so built files that git ignores
# (DomainScheduler.exe) are inside too.
files = sorted(os.path.relpath(os.path.join(d, f), pb).replace(os.sep, '/') for d, _, fs in os.walk(pb) for f in fs)
need = ['Executables/setup-plan.json', 'Executables/expected.json', 'Executables/Run-Setup.ps1', 'Executables/DomainScheduler.exe', 'playbook.conf']
missing = [n for n in need if n not in files]
if missing:
    sys.exit('payload: missing ' + ', '.join(missing) + ' (run ../build.sh first)')
buf = bytearray(b'DOSPAY1\0' + struct.pack('<I', len(files)))
for f in files:
    p = f.encode()
    data = open(os.path.join(pb, f), 'rb').read()
    buf += struct.pack('<H', len(p)) + p + struct.pack('<Q', len(data)) + data
buf += hashlib.sha256(buf).digest()
open(out, 'wb').write(buf)
print(f'payload: {len(files)} files, {len(buf) / 1048576:.1f} MB')
