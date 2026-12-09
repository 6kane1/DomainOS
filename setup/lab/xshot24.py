"""xshot24.py out.png: grabs the Xvfb screen (WINELAB_DISPLAY) through xwd; handles 24 and 32 bits per pixel."""
import os, subprocess, struct, sys
from PIL import Image
X = os.path.expanduser('~/sdk/libs/xvfb/root')
env = dict(os.environ, DISPLAY=':' + os.environ.get('WINELAB_DISPLAY', '77'), LD_LIBRARY_PATH=X + '/usr/lib/x86_64-linux-gnu')
raw = subprocess.run([X + '/usr/bin/xwd', '-root', '-silent'], env=env, capture_output=True, check=True).stdout
h = struct.unpack('>25I', raw[:100]); hs, w, hgt, bpp, bpl, ncol = h[0], h[4], h[5], h[11], h[12], h[19]
off = hs + ncol * 12
mode = 'BGR' if bpp == 24 else 'BGRX'
img = Image.frombuffer('RGB' if bpp == 24 else 'RGBX', (w, hgt), raw[off:off + bpl * hgt], 'raw', mode, bpl, 1).convert('RGB')
img.save(sys.argv[1]); print(w, hgt, bpp)
