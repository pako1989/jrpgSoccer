"""Tifosi delle tribune: teste viste davanti e di spalle, busti bianchi da colorare in gioco (scripts/stadium.gd).

Foglio 8x5 celle da 64 pixel: righe 0-1 teste davanti, righe 2-3 le stesse di spalle, riga 4 busti (braccia giu', su, una su, sciarpa).
"""
import os
import random

from PIL import Image, ImageDraw

C, S = 64, 4
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'ui_hd')
INK = (44, 32, 52)
HAIR = ['#2b2433', '#5b3a26', '#c98d42', '#f0c95a', '#94402c', '#3c4f86', '#dcdce6', '#7d55b4', '#241c22', '#7a4a2c', '#e58a3a', '#466b52', '#1f2438', '#b0563c', '#f3dfa0', '#59303f']
SKIN = ['#fbd9ba', '#f3c49c', '#d49a6c', '#8f5f40']
sheet = Image.new('RGBA', (8 * C * S, 5 * C * S), (0, 0, 0, 0))
d = ImageDraw.Draw(sheet)
r = random.Random(4)


def at(cx, cy, *v):
    return [(cx * C + v[i]) * S if i % 2 == 0 else (cy * C + v[i]) * S for i in range(len(v))]


def rgb(h):
    return tuple(bytes.fromhex(h[1:]))


def dark(c, k=.78):
    return tuple(int(x * k) for x in c)


for i in range(16):
    x, y = i % 8, i // 8
    h, s, kind = rgb(HAIR[i]), rgb(SKIN[i * 7 % 4 if i % 5 else 0]), i % 6
    for back in (0, 1):
        q = y + 2 * back
        e = lambda a, b, c, e_, f, o=INK, w=2: d.ellipse(at(x, q, a, b, c, e_), fill=f, outline=o, width=int(w * S))
        if kind == 1:                                   # capelli lunghi
            d.rounded_rectangle(at(x, q, 11, 20, 53, 58), radius=12 * S, fill=dark(h), outline=INK, width=2 * S)
        if kind == 2:                                   # codini
            e(3, 24, 17, 46, h), e(47, 24, 61, 46, h)
        if kind == 5:                                   # chignon
            e(23, 0, 41, 18, h)
        if not back:
            e(10, 32, 18, 42, s), e(46, 32, 54, 42, s)
        e(12, 9, 52, 53, h if back else s)
        if back:
            for k in (24, 32, 40):
                d.arc(at(x, q, k - 10, 10, k + 10, 44), 55, 125, fill=dark(h), width=2 * S)
            if kind in (0, 3, 4):                       # nuca
                d.chord(at(x, q, 20, 40, 44, 55), 10, 170, fill=s)
        else:
            d.chord(at(x, q, 11, 8, 53, 50), 180, 360, fill=h, outline=INK, width=2 * S)
            n = 4 + i % 2
            w = 40 / n
            for k in range(n):                          # frangia a ciocche
                a = 12 + k * w
                d.polygon(at(x, q, a, 26, a + w, 26, a + w * (.2 if i % 2 else .7), 35 + (k * 5 + i) % 5), fill=h)
            d.arc(at(x, q, 19, 12, 45, 34), 200, 260, fill=tuple(min(255, v + 60) for v in h), width=3 * S)
            for ex in (24, 40):
                if i % 7 == 3:                          # occhi chiusi, contento
                    d.arc(at(x, q, ex - 4, 34, ex + 4, 43), 190, 350, fill=INK, width=2 * S)
                else:
                    d.ellipse(at(x, q, ex - 3, 33, ex + 3, 43), fill=INK)
                    d.ellipse(at(x, q, ex - 2, 34.5, ex + .4, 37.5), fill=(255, 255, 255))
                d.ellipse(at(x, q, ex - 6 if ex < 32 else ex + 1, 42, ex - 1 if ex < 32 else ex + 6, 45), fill=(240, 140, 130))
            if i % 3:                                   # bocca aperta
                d.chord(at(x, q, 27, 40, 37, 50), 0, 180, fill=(176, 58, 62), outline=INK, width=S)
            else:
                d.arc(at(x, q, 27, 40, 37, 48), 20, 160, fill=INK, width=2 * S)
        if kind == 4:                                   # berretto
            d.chord(at(x, q, 10, 5, 54, 47), 180, 360, fill=(236, 90, 60) if i % 4 else (60, 110, 210), outline=INK, width=2 * S)
            if not back:
                d.rounded_rectangle(at(x, q, 14, 23, 50, 29), radius=3 * S, fill=(250, 250, 250), outline=INK, width=S)

W, G = (255, 255, 255), (205, 205, 215)
for i in range(4):
    def arm(side, up):
        a = 32 + side * 15
        p = at(i, 4, a, 34, a + side * 9, 8) if up else at(i, 4, a, 32, a + side * 5, 54)
        for w, c in ((13, INK), (9, W)):
            d.line(p, fill=c, width=w * S)
            for k in (0, 2):
                d.ellipse([p[k] - w * S / 2, p[k + 1] - w * S / 2, p[k] + w * S / 2, p[k + 1] + w * S / 2], fill=c)
    for side in (-1, 1):
        arm(side, i == 1 or i == 3 or (i == 2 and side > 0))
    d.rounded_rectangle(at(i, 4, 15, 22, 49, 70), radius=11 * S, fill=W, outline=INK, width=2 * S)
    d.line(at(i, 4, 32, 40, 32, 64), fill=G, width=2 * S)
    if i == 3:                                          # sciarpa tesa sopra la testa
        d.rounded_rectangle(at(i, 4, 4, 1, 60, 13), radius=3 * S, fill=W, outline=INK, width=2 * S)
        for k in range(12, 60, 12):
            d.line(at(i, 4, k, 3, k, 11), fill=G, width=3 * S)
# la riga dei busti non deve sbordare nelle celle vicine
sheet.resize((8 * C, 5 * C), Image.LANCZOS).save(f'{R}/tifosi.webp', quality=92, method=6)
