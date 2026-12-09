"""xshot.py out.png: grabs the Xvfb :77 screen through xwd and writes a PNG (ZPixmap 24/32 bpp)."""
import os, subprocess, struct, sys
from PIL import Image
X = os.path.expanduser('~/sdk/libs/xvfb/root')
env = dict(os.environ, DISPLAY=':' + os.environ.get('WINELAB_DISPLAY', '77'), LD_LIBRARY_PATH=X + '/usr/lib/x86_64-linux-gnu')
raw = subprocess.run([X + '/usr/bin/xwd', '-root', '-silent'], env=env, capture_output=True, check=True).stdout
h = struct.unpack('>25I', raw[:100]); hs, w, hgt, bpl, ncol = h[0], h[4], h[5], h[12], h[19]
off = hs + ncol * 12
img = Image.frombuffer('RGBX', (w, hgt), raw[off:off + bpl * hgt], 'raw', 'BGRX', bpl, 1).convert('RGB')
img.save(sys.argv[1]); print(w, hgt)
