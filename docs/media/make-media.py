#!/usr/bin/env python3
"""Draws the header pictures of the READMEs as SVG: python3 docs/media/make-media.py [FOLDER for the profile pictures]

Every text is turned into outlines, so the picture needs no font on the reader's side. One picture for a wide page, one
for a phone (-phone), English and Russian. The values that change in the picture are real entries of the task files.
No version numbers, dates or hashes here: the pictures must not go out of date.
Needs: pip install fonttools uharfbuzz. Fonts: toolbox/app/res/Fonts (Golos Text, JetBrains Mono, OFL).
social-preview.png is a 1280x640 screenshot of social.svg (written next to the profile pictures)."""
import math, os, sys
import uharfbuzz as hb
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, '..', '..')
FONTS = os.path.join(REPO, 'toolbox', 'app', 'res', 'Fonts')
BG, INK, GREY = '#08080A', '#FFFFFF', '#A6A6AE'


class Font:
    def __init__(self, name):
        path = os.path.join(FONTS, name)
        self.tt = TTFont(path)
        self.glyphs, self.order = self.tt.getGlyphSet(), self.tt.getGlyphOrder()
        self.hb, self.upm = hb.Font(hb.Face(hb.Blob.from_file_path(path))), self.tt['head'].unitsPerEm

    def shape(self, s):
        b = hb.Buffer(); b.add_str(s); b.guess_segment_properties(); hb.shape(self.hb, b, {'calt': False, 'liga': False})
        return [(self.order[i.codepoint], p.x_advance) for i, p in zip(b.glyph_infos, b.glyph_positions)]

    def width(self, s, size, track=0):
        return sum(a for _, a in self.shape(s)) * size / self.upm + track * size * (len(s) - 1)

    def left(self, s):
        """the empty space before the first letter, for a wordmark that starts exactly at the margin"""
        pen = BoundsPen(self.glyphs); self.glyphs[self.shape(s)[0][0]].draw(pen)
        return pen.bounds[0] / self.upm

    def path(self, s, x, y, size, track=0):
        k, pen = size / self.upm, SVGPathPen(self.glyphs, lambda v: f'{v:.1f}'.rstrip('0').rstrip('.'))
        for g, adv in self.shape(s):
            self.glyphs[g].draw(TransformPen(pen, (k, 0, 0, -k, x, y)))
            x += adv * k + track * size
        return pen.getCommands()


BOLD, TEXT, MONO = Font('GolosText-SemiBold.ttf'), Font('GolosText-Regular.ttf'), Font('JetBrainsMono-Medium.ttf')


def spectrum(n=24, light=.72, chroma=.2):
    """the full circle of hues, as in the line of the website"""
    out = []
    for i in range(n + 1):
        h = math.radians(20 + 360 * i / n)
        a, b = chroma * math.cos(h), chroma * math.sin(h)
        l, m, s = ((light + p * a + q * b) ** 3 for p, q in ((.3963377774, .2158037573), (-.1055613458, -.0638541728), (-.0894841775, -1.291485548)))
        rgb = (4.0767416621 * l - 3.3077115913 * m + .2309699292 * s, -1.2684380046 * l + 2.6097574011 * m - .3413193965 * s,
               -.0041960863 * l - .7034186147 * m + 1.707614701 * s)
        c = [round(255 * (12.92 * v if v <= .0031308 else 1.055 * v ** (1 / 2.4) - .055)) for v in (min(1, max(0, v)) for v in rgb)]
        out.append(f'<stop offset="{i / n:.3f}" stop-color="#{c[0]:02x}{c[1]:02x}{c[2]:02x}"/>')
    return ''.join(out)


def wrap(font, s, size, width):
    lines, cur = [], ''
    for w in s.split(' '):
        t = (cur + ' ' + w).strip()
        if cur and font.width(t, size) > width: lines.append(cur); cur = w
        else: cur = t
    return lines + [cur]


def picture(words, text, scenes, alt, w, h, m, line_y, text_xy, text_w, text_size, val_xy, val_size, name_size, moving=True):
    """words: [(text, baseline)] of the wordmark, one size for all of them; scenes: [(name, before, after)]"""
    track = -.055
    size = min([(w - 2 * m) / (BOLD.width(t, 1, track) - .02) for t, _ in words] + [330 if len(words) == 1 else 255])
    mark = ''.join(BOLD.path(t, m - BOLD.left(t) * size, y, size, track) for t, y in words)
    d = size * .012                                                     # how far the red and the blue copy stand apart
    n, step = len(scenes), 4
    total = n * step
    on, off = 100 / n * .10, 100 / n * .92
    css = (f'.r{{transform:translate({-d:.1f}px,{d * .35:.1f}px)}}.b{{transform:translate({d:.1f}px,{-d * .35:.1f}px)}}.s{{opacity:0}}.s0{{opacity:1}}')
    if moving:
        css += (f'@media(prefers-reduced-motion:no-preference){{.r{{animation:r 9s ease-in-out infinite}}.b{{animation:b 9s ease-in-out infinite}}'
                f'.l{{animation:l 9s linear infinite}}' + (f'.s{{animation:s {total}s linear infinite both}}' if n > 1 else '') +
                ''.join(f'.s{i}{{animation-delay:{(i - n) * step - .5}s}}' for i in range(n) if n > 1) + '}'
                f'@keyframes r{{0%,100%{{transform:translate({-d:.1f}px,{d * .35:.1f}px)}}45%{{transform:translate({-d * 1.7:.1f}px,{-d * .3:.1f}px)}}60%{{transform:translate({-d * .4:.1f}px,{d * .5:.1f}px)}}}}'
                f'@keyframes b{{0%,100%{{transform:translate({d:.1f}px,{-d * .35:.1f}px)}}45%{{transform:translate({d * 1.7:.1f}px,{d * .3:.1f}px)}}60%{{transform:translate({d * .4:.1f}px,{-d * .5:.1f}px)}}}}'
                f'@keyframes l{{to{{transform:translateX({-w}px)}}}}'
                f'@keyframes s{{0%{{opacity:0}}{on:.1f}%,{off:.1f}%{{opacity:1}}{100 / n:.1f}%,100%{{opacity:0}}}}')
    x, y = text_xy
    lines = ''.join(TEXT.path(t, x, y + i * text_size * 1.42, text_size) for i, t in enumerate(wrap(TEXT, text, text_size, text_w)))
    sc = ''
    vx, vy = val_xy
    for i, (name, a, b) in enumerate(scenes):
        g, cx = '', vx
        if a:
            g += f'<path fill="{GREY}" d="{MONO.path(a, cx, vy, val_size, -.04)}"/>'
            cx += MONO.width(a, val_size, -.04) + val_size * .42
            t, k = val_size * .075, val_size * .22                       # the arrow
            ay = vy - val_size * .36
            g += f'<path fill="none" stroke="{GREY}" stroke-width="{t:.1f}" d="M{cx:.1f} {ay:.1f}h{val_size * .72:.1f}m{-k:.1f} {-k:.1f}l{k:.1f} {k:.1f}l{-k:.1f} {k:.1f}"/>'
            cx += val_size * 1.14
        g += f'<path d="{MONO.path(b, cx, vy, val_size, -.04)}"/>'
        g += f'<path d="{MONO.path(name, vx, vy + name_size * 2.05, name_size)}"/>'
        end = max(cx + MONO.width(b, val_size, -.04), vx + MONO.width(name, name_size))
        assert end <= w - m + 1, f'{name}: {end:.0f} of {w - m}'
        sc += f'<g class="s s{i}">{g}</g>'
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" role="img"><title>{alt}</title><style>{css}</style>'
            f'<defs><linearGradient id="g" gradientUnits="userSpaceOnUse" x1="0" x2="{w}" spreadMethod="repeat">{spectrum()}</linearGradient>'
            f'<clipPath id="c"><path d="M{m} {line_y}h{w - 2 * m}v4H{m}z"/></clipPath><path id="w" d="{mark}"/></defs>'
            f'<path fill="{BG}" d="M0 0h{w}v{h}H0z"/>'
            f'<g style="isolation:isolate"><use href="#w" fill="#0f0"/><use href="#w" class="r" fill="#f00" style="mix-blend-mode:screen"/>'
            f'<use href="#w" class="b" fill="#00f" style="mix-blend-mode:screen"/></g>'
            f'<g clip-path="url(#c)"><path class="l" fill="url(#g)" d="M0 {line_y}h{2 * w}v4H0z"/></g>'
            f'<g fill="{INK}"><path d="{lines}"/>{sc}</g></svg>\n')


def pair(folder, name, word, texts, scenes, alts):
    for l in texts:
        sc = scenes[l] if isinstance(scenes, dict) else scenes
        two = word.split(' ')
        wide = picture([(word, 296)], texts[l], sc, alts[l], 1600, 570, 56, 362, (56, 436), 660, 30, (860, 450), 58, 25)
        base = [250, 250 + 200][:len(two)]
        off = 0 if len(two) == 2 else -200
        phone = picture([(t, b) for t, b in zip(two, base)], texts[l], sc, alts[l], 800, 890 + off, 40, 510 + off, (40, 590 + off), 720, 38,
                        (40, 790 + off), 56, 30)
        for suffix, svg in (('', wide), ('-phone', phone)):
            open(os.path.join(folder, f'{name}{suffix}-{l}.svg'), 'w', encoding='utf-8').write(svg)


if __name__ == '__main__':
    N = {'en': 'not set', 'ru': 'не задано'}
    os_scenes = {l: [('PriorityControl\\Win32PrioritySeparation', '2', '38'), ('Policies\\…\\GameDVR\\AllowGameDVR', N[l], '0'),
                     ('GraphicsDrivers\\HwSchMode', N[l], '2'), ('DeliveryOptimization\\DODownloadMode', N[l], '0')] for l in N}
    os_text = {'en': 'Windows 11 Pro 25H2 and 26H2 for games. Every change has an exact value, a reason, a check and an undo.',
               'ru': 'Windows 11 Pro 25H2 и 26H2 для игр. У каждого изменения есть точное значение, причина, проверка и откат.'}
    alt = {'en': 'Domain OS: Windows 11 Pro for games', 'ru': 'Domain OS: Windows 11 Pro для игр'}
    pair(HERE, 'header', 'Domain OS', os_text, os_scenes, alt)
    pair(os.path.join(REPO, 'toolbox', 'docs', 'media'), 'header', 'Toolbox',
         {'en': 'Sets the priorities of a game’s own threads by the rules of its profile and puts them back when the game closes.',
          'ru': 'Выставляет приоритеты собственных потоков игры по правилам профиля и возвращает их, когда игра закрывается.'},
         [('cs2.exe  MainThrd', '', 'Highest'), ('cs2.exe  D3D11RenderThread', '', 'Above normal'), ('cs2.exe  GlobPool', '', 'Above normal'),
          ('cs2.exe  embree3.dll', '', 'Lowest')],
         {'en': 'Domain OS Toolbox', 'ru': 'Domain OS Toolbox'})
    if len(sys.argv) > 1:
        out = sys.argv[1]
        pair(out, 'header', '6kane1', {'en': 'Windows 11 internals under games: documented changes, a check for every value, an undo.',
                                       'ru': 'Устройство Windows 11 под играми: описанные изменения, проверка каждого значения, откат.'},
             os_scenes, {'en': '6kane1, author and developer of Domain OS', 'ru': '6kane1, автор и разработчик Domain OS'})
        open(os.path.join(out, 'social.svg'), 'w', encoding='utf-8').write(
            picture([('Domain OS', 348)], os_text['en'], os_scenes['en'][:1], alt['en'], 1280, 640, 56, 418, (56, 492), 560, 27, (690, 504), 54, 22, moving=False))
