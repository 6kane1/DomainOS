#!/usr/bin/env python3
"""Domain OS - draws the appearance files of the playbook (2.5.8): playbook/Executables/Appearance/

    drive.ico      the system drive icon (Explorer, This PC), 16-256 px
    folder.ico     the icon of the Domain OS folder in the Start menu, 16-256 px
    oem-logo.bmp   the logo of Settings > System > About (OEMInformation\\Logo): 120 x 120, 24-bit, no transparency

Run from anywhere: python3 tools/gen-appearance-assets.py   (needs Pillow; the files are committed, build.sh does not run it)

The drawings are the drive and folder icons of the "Datasheet" mockup (DomainOps/docs/mockups/system-visuals-1211,
gen.py drive_svg / folder_svg / avatar_svg): graphite #3F3F46, ink #111418, hairline #A1A1AA, the Domain OS mark in
#F5F5F7 (a 2x2 grid of squares turned 45 degrees, one filled). The same files are used by both themes.
Every size is drawn on its own (8x supersampled, then reduced), with lines at least one pixel wide, so 16 px stays sharp.
"""
import math
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'playbook', 'Executables', 'Appearance')
SS = 8
SIZES = [16, 20, 24, 32, 40, 48, 64, 256]
GRAPHITE, INK, HAIR, WHITE = (0x3F, 0x3F, 0x46), (0x11, 0x14, 0x18), (0xA1, 0xA1, 0xAA), (0xF5, 0xF5, 0xF7)


def rgba(c, a=255):
    return c + (a,)


class Canvas:
    """Draws in a 64-unit grid on a supersampled RGBA image of the final size."""

    def __init__(self, size, units=64, bg=None):
        self.px = size * SS
        self.k = self.px / units
        self.size = size
        self.img = Image.new('RGBA', (self.px, self.px), rgba(bg) if bg else (0, 0, 0, 0))

    def line_w(self, w):
        # at least one final pixel
        return max(w * self.k, SS * 1.0)

    def poly(self, pts, fill):
        ImageDraw.Draw(self.img).polygon([(x * self.k, y * self.k) for x, y in pts], fill=rgba(fill))

    def rect(self, x, y, w, h, fill, edge=None, ew=1.0):
        if edge:
            t = self.line_w(ew) / self.k
            self.poly([(x - t / 2, y - t / 2), (x + w + t / 2, y - t / 2), (x + w + t / 2, y + h + t / 2), (x - t / 2, y + h + t / 2)], edge)
            self.poly([(x + t / 2, y + t / 2), (x + w - t / 2, y + t / 2), (x + w - t / 2, y + h - t / 2), (x + t / 2, y + h - t / 2)], fill)
        else:
            self.poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], fill)

    def mark(self, cx, cy, s, colour, sw):
        """The Domain OS mark centred on (cx, cy), s units wide (mark() of gen_walls.py)."""
        k = s / 18.0
        t = self.line_w(sw) / self.k            # stroke in grid units
        ring = Image.new('L', self.img.size, 0)
        d = ImageDraw.Draw(ring)

        def sq(x0, y0, side):
            pts = []
            for px, py in ((x0, y0), (x0 + side, y0), (x0 + side, y0 + side), (x0, y0 + side)):
                # rotate 45 degrees about (9, 9), then scale and move
                dx, dy = px - 9, py - 9
                rx, ry = dx * math.cos(math.pi / 4) - dy * math.sin(math.pi / 4), dx * math.sin(math.pi / 4) + dy * math.cos(math.pi / 4)
                pts.append(((cx + rx * k) * self.k, (cy + ry * k) * self.k))
            return pts
        tl = t / k
        for x0, y0, filled in ((3.2, 3.2, False), (10.2, 3.2, True), (3.2, 10.2, False), (10.2, 10.2, False)):
            if filled:
                d.polygon(sq(x0, y0, 4.6), fill=255)
            else:
                d.polygon(sq(x0 - tl / 2, y0 - tl / 2, 4.6 + tl), fill=255)
                d.polygon(sq(x0 + tl / 2, y0 + tl / 2, 4.6 - tl), fill=0)
        self.img.paste(Image.new('RGBA', self.img.size, rgba(colour)), (0, 0), ring)

    def final(self):
        return self.img.resize((self.size, self.size), Image.LANCZOS)


def drive(size):
    c = Canvas(size)
    c.poly([(10, 18), (54, 18), (58, 26), (6, 26)], GRAPHITE)
    c.rect(6, 26, 52, 16, INK, HAIR, 1.0)
    c.mark(16, 34, 10, WHITE, 1.3)
    c.rect(44, 33, 8, 2, WHITE)
    return c.final()


def folder(size):
    c = Canvas(size)
    c.poly([(6, 14), (24, 14), (29, 19), (58, 19), (58, 52), (6, 52)], GRAPHITE)
    c.rect(6, 24, 52, 28, INK, HAIR, 1.0)
    c.mark(32, 38, 14, WHITE, 1.3)
    return c.final()


def logo():
    c = Canvas(120, units=100, bg=INK)
    c.mark(50, 50, 44, WHITE, 1.6)
    return c.final().convert('RGB')


def save_ico(fn, path):
    imgs = [fn(s) for s in SIZES]
    big = imgs[-1]
    big.save(path, format='ICO', sizes=[(s, s) for s in SIZES], append_images=imgs[:-1])


def main():
    os.makedirs(OUT, exist_ok=True)
    save_ico(drive, os.path.join(OUT, 'drive.ico'))
    save_ico(folder, os.path.join(OUT, 'folder.ico'))
    logo().save(os.path.join(OUT, 'oem-logo.bmp'), format='BMP')
    for n in ('drive.ico', 'folder.ico', 'oem-logo.bmp'):
        print(n, os.path.getsize(os.path.join(OUT, n)), 'bytes')


if __name__ == '__main__':
    main()
