#!/usr/bin/env python3
"""Renders the GitHub art of Domain OS: docs/media/social-preview.png (1280x640), banner.png (1600x400), flow.png.
Strictly monochrome (black, white, greys; no colour, no gradients). Fonts: Inter (folder in DOS_FONTS, default
docs/media/fonts/) and Noto Sans Mono. Run: DOS_FONTS=<folder> python3 docs/media/make-media.py
The pictures describe Domain OS Setup: its four sections Setup, Check, Update, Undo (no version number in them)."""
import math, os
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.environ.get('DOS_FONTS', os.path.join(HERE, 'fonts', ''))  # a folder with the Inter TTF files
MONO = '/usr/share/fonts/truetype/noto/NotoSansMono-Regular.ttf'
MONO_B = '/usr/share/fonts/truetype/noto/NotoSansMono-Bold.ttf'
BG, PANEL, LINE, INK, MUTED, DIM = '#09090B', '#111113', '#2A2A2E', '#F4F4F5', '#A1A1AA', '#63636B'
K = 2  # supersampling


def F(name, size):
    path = name if name.startswith('/') else FONTS + name
    return ImageFont.truetype(path, size * K)


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.im = Image.new('RGB', (w * K, h * K), BG)
        self.g = ImageDraw.Draw(self.im)
        self.bg = BG

    def text(self, xy, s, font, fill=INK, anchor='la', spacing=0):
        if spacing:  # letter-spaced mono labels
            x, y = xy
            if anchor[0] == 'r':
                x -= self.tw(s, font, spacing)
            for ch in s:
                self.g.text((x * K, y * K), ch, font=font, fill=fill, anchor='l' + anchor[1])
                x += self.g.textlength(ch, font=font) / K + spacing
            return
        self.g.text((xy[0] * K, xy[1] * K), s, font=font, fill=fill, anchor=anchor)

    def tw(self, s, font, spacing=0):
        return self.g.textlength(s, font=font) / K + spacing * len(s)

    def rect(self, box, outline=LINE, fill=None, width=1, r=0):
        b = [v * K for v in box]
        self.g.rounded_rectangle(b, radius=r * K, outline=outline, fill=fill, width=width * K)

    def line(self, pts, fill=LINE, width=1):
        self.g.line([(x * K, y * K) for x, y in pts], fill=fill, width=width * K)

    def poly(self, pts, fill=INK):
        self.g.polygon([(x * K, y * K) for x, y in pts], fill=fill)

    def logo(self, cx, cy, size):
        """The Domain OS mark: four squares on a 45 degree grid, the right one filled (favicon.svg geometry)."""
        s = size / 18.0
        rot = math.radians(45)

        def tr(x, y):  # rotate around (9, 9), then scale and centre
            dx, dy = x - 9, y - 9
            return (cx + (dx * math.cos(rot) - dy * math.sin(rot)) * s, cy + (dx * math.sin(rot) + dy * math.cos(rot)) * s)
        for (x, y, filled) in [(3.2, 3.2, False), (10.2, 3.2, True), (3.2, 10.2, False), (10.2, 10.2, False)]:
            h = 0.75  # half of the 1.5 stroke of favicon.svg: outer edge = square + h, inner = square - h
            if filled:
                self.poly([tr(x, y), tr(x + 4.6, y), tr(x + 4.6, y + 4.6), tr(x, y + 4.6)], INK)
                continue
            self.poly([tr(x - h, y - h), tr(x + 4.6 + h, y - h), tr(x + 4.6 + h, y + 4.6 + h), tr(x - h, y + 4.6 + h)], INK)
            self.poly([tr(x + h, y + h), tr(x + 4.6 - h, y + h), tr(x + 4.6 - h, y + 4.6 - h), tr(x + h, y + 4.6 - h)], self.bg)

    def save(self, name):
        self.im.resize((self.w, self.h), Image.LANCZOS).save(os.path.join(HERE, name), optimize=True)


# Domain OS is installed, checked, updated and undone with Domain OS Setup (DomainOS-Setup.exe), four sections.
STEPS = [('01', 'Setup', ('DomainOS-Setup.exe:', 'PC check, options, Install', 'state saved first')),
         ('02', 'Check', ('Domain OS Setup >', 'Check', 'reads only: PASS, WARN, FAIL')),
         ('03', 'Update', ('the signed list,', 'stable or test with a key', 'checked by SHA-256')),
         ('04', 'Undo', ('Domain OS Setup >', 'Undo', 'saved state put back'))]
SHORT = {'Setup': 'DomainOS-Setup.exe, the options', 'Check': 'reads only, report on the desktop',
         'Update': 'the signed list, SHA-256', 'Undo': 'the saved state put back'}


def social():
    c = Canvas(1280, 640)
    c.rect((40, 40, 1240, 600), r=14)
    c.text((104, 112), 'DOMAIN OS', F(MONO, 17), MUTED, spacing=3)
    c.text((1176, 112), 'WINDOWS 11 PRO  25H2 / 26H2', F(MONO, 17), MUTED, anchor='ra', spacing=3)
    c.logo(170, 300, 132)
    c.text((268, 300), 'Domain OS', F('Inter-SemiBold.ttf', 104), anchor='lm')
    c.text((104, 420), 'Windows 11 for games. Every change explained,', F('Inter-Regular.ttf', 32), MUTED)
    c.text((104, 462), 'checked and undone without reinstalling Windows.', F('Inter-Regular.ttf', 32), MUTED)
    c.line([(104, 524), (1176, 524)])
    x = 104
    for i, (_, name, _) in enumerate(STEPS):
        c.text((x, 552), name.upper(), F(MONO_B, 17), INK, spacing=3)
        x += c.tw(name.upper(), F(MONO_B, 17), 3) + 18
        if i < len(STEPS) - 1:
            c.line([(x, 562), (x + 26, 562)], INK, 2)
            c.poly([(x + 26, 556), (x + 34, 562), (x + 26, 568)])
            x += 52
    c.text((1176, 552), '6KANE1.GITHUB.IO/DOMAINOS', F(MONO, 17), MUTED, anchor='ra', spacing=3)
    c.save('social-preview.png')


def banner():
    c = Canvas(1600, 400)
    c.rect((24, 24, 1576, 376), r=12)
    c.logo(150, 200, 120)
    c.text((240, 170), 'Domain OS', F('Inter-SemiBold.ttf', 84), anchor='lm')
    c.text((242, 248), 'Windows 11 Pro 25H2 / 26H2 for games', F('Inter-Regular.ttf', 28), MUTED, anchor='lm')
    c.line([(940, 72), (940, 328)])
    y = 100
    for num, name, _ in STEPS:
        c.text((990, y), num, F(MONO, 18), DIM, anchor='lm')
        c.text((1040, y), name.upper(), F(MONO_B, 19), INK, anchor='lm', spacing=3)
        c.text((1196, y), SHORT[name], F('Inter-Regular.ttf', 20), MUTED, anchor='lm')
        y += 66
    c.save('banner.png')


def flow():
    c = Canvas(1600, 450)
    c.text((48, 64), 'SETUP, CHECK, UPDATE, UNDO', F(MONO, 18), MUTED, spacing=3)
    c.text((1552, 64), 'DOMAIN OS SETUP', F(MONO, 18), MUTED, anchor='ra', spacing=3)
    bw, gap, top, bot = 340, 48, 110, 400
    for i, (num, name, lines) in enumerate(STEPS):
        x0 = 48 + i * (bw + gap)
        c.rect((x0, top, x0 + bw, bot), outline=LINE, fill=PANEL, r=10)
        c.text((x0 + 28, top + 44), num, F(MONO, 18), DIM, anchor='lm')
        c.text((x0 + 28, top + 108), name, F('Inter-SemiBold.ttf', 44), anchor='lm')
        c.line([(x0 + 28, top + 158), (x0 + bw - 28, top + 158)])
        for k, s in enumerate(lines):
            c.text((x0 + 28, top + 192 + k * 32), s, F('Inter-Regular.ttf', 20), INK if k < 2 and name in ('Setup', 'Check', 'Undo') and k == 1 else MUTED, anchor='lm')
        if i < len(STEPS) - 1:
            ax, ay = x0 + bw + 10, (top + bot) / 2
            c.line([(ax, ay), (ax + gap - 26, ay)], INK, 2)
            c.poly([(ax + gap - 28, ay - 7), (ax + gap - 18, ay), (ax + gap - 28, ay + 7)])
    c.save('flow.png')


if __name__ == '__main__':
    social(); banner(); flow()
    print('written:', ', '.join(os.path.join(HERE, n) for n in ('social-preview.png', 'banner.png', 'flow.png')))
