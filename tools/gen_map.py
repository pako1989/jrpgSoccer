"""Mappa esplorabile: terreno e oggetti di ogni zona in assets/map/, geometria in data/map.json.
Le persone e i loro dialoghi stanno in data/world.json."""
import json, math, os, random
import numpy as np
from pix import *
from gen_bg import crowd
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
OUT = R + '/assets/map/'
PROPS = {}      # nome -> (immagine, ingombro relativo alla base)


# --- terreni ---------------------------------------------------------------
def noise_tex(w, h, base, amp=.07, seed=1, cell=2):
    rs = np.random.RandomState(seed)
    n = rs.choice([-amp, 0, 0, 0, amp * .8], size=(h // cell + 1, w // cell + 1))
    n = np.kron(n, np.ones((cell, cell)))[:h, :w]
    a = np.array(rgb(base), float)[None, None] * (1 + n[..., None])
    return Image.fromarray(np.clip(a, 0, 255).astype('uint8'), 'RGB')


def grass(w, h, seed=1, col='#62b552'):
    im = noise_tex(w, h, col, .035, seed, 4)
    d = ImageDraw.Draw(im)
    r = random.Random(seed)
    for _ in range(w * h // 700):
        x, y = r.randrange(w), r.randrange(h)
        c = shade(col, .22)
        d.line([(x, y), (x - 1, y - 3)], fill=c)
        d.line([(x + 2, y), (x + 3, y - 3)], fill=c)
    for _ in range(w * h // 9000):
        x, y = r.randrange(w), r.randrange(h)
        d.rectangle([x, y, x + 2, y + 2], fill=r.choice([(255, 250, 220), (255, 214, 90), (240, 140, 160)]))
    return im


def tiles(im, box, c1, c2, tw=20, th=10, seed=2, edge='#8a7a68', shape=None):
    """Lastricato a mattoni sfalsati, dentro un rettangolo o una forma."""
    x0, y0, x1, y1 = box
    t = Image.new('RGB', (x1 - x0, y1 - y0), rgb(shade(c1, .22)))
    d = ImageDraw.Draw(t)
    r = random.Random(seed)
    for j, y in enumerate(range(0, y1 - y0, th)):
        for x in range(-(j % 2) * tw // 2, x1 - x0, tw):
            d.rectangle([x, y, x + tw - 2, y + th - 2], fill=mix(c1, c2, r.random()))
    m = Image.new('L', t.size, 0)
    md = ImageDraw.Draw(m)
    (md.ellipse if shape == 'round' else md.rectangle)([0, 0, x1 - x0 - 1, y1 - y0 - 1], fill=255)
    if edge:
        e = m.filter(ImageFilter.MaxFilter(3))
        big = Image.new('L', (t.width + 8, t.height + 8), 0)
        big.paste(e, (4, 4))
        big = big.filter(ImageFilter.MaxFilter(7))
        im.paste(rgb(edge), (x0 - 4, y0 - 4), big)
    im.paste(t, (x0, y0), m)


def sand(im, box, seed=3):
    x0, y0, x1, y1 = box
    im.paste(noise_tex(x1 - x0, y1 - y0, '#f0dca0', .04, seed, 3), (x0, y0))


def water(im, box, shore=True, seed=5):
    x0, y0, x1, y1 = box
    im.paste(noise_tex(x1 - x0, y1 - y0, '#3a8fd0', .025, seed, 6), (x0, y0))
    d = ImageDraw.Draw(im)
    if shore:
        for k, c in ((0, '#ffffff'), (4, '#a8e4f0'), (12, '#6cc0e4')):
            pts = [(x, y0 + k + 3 * math.sin(x / 17.0)) for x in range(x0, x1 + 1, 4)]
            nxt = 4 if k == 0 else 8
            d.polygon(pts + [(x1, y0 + k + nxt), (x0, y0 + k + nxt)], fill=rgb(c))


def planks(im, box, seed=6, vertical=False):
    x0, y0, x1, y1 = box
    d = ImageDraw.Draw(im)
    r = random.Random(seed)
    d.rectangle([x0 - 3, y0, x1 + 3, y1 + 6], fill=shade('#7a5232', .4))
    for y in range(y0, y1, 9):
        d.rectangle([x0, y, x1, y + 7], fill=mix('#c89a62', '#a87a48', r.random()))
        d.point([(x0 + 4, y + 3), (x1 - 4, y + 3)], fill=INK)
    for y in range(y0 + 10, y1, 60):
        for x in (x0 - 4, x1 - 2):
            d.rectangle([x, y, x + 6, y + 14], fill=INK)
            d.rectangle([x + 1, y + 1, x + 5, y + 12], fill=rgb('#e8e0d0'))


# --- oggetti ---------------------------------------------------------------
def prop(name, w, h, foot, fn, shadow=True):
    """foot = (dx, dy, larghezza, altezza) rispetto al centro della base; None = attraversabile."""
    if name not in PROPS:
        im = Image.new('RGBA', (w, h))
        d = ImageDraw.Draw(im)
        if shadow and foot:
            d.ellipse([w / 2 + foot[0] - 3, h - 9, w / 2 + foot[0] + foot[2] + 5, h - 1], fill=(20, 40, 50, 80))
        fn(d, w, h)
        im.save(OUT + name + '.png')
        PROPS[name] = foot
    return name


def box(d, b, fill, w=1):
    d.rectangle(b, fill=INK)
    d.rectangle([b[0] + w, b[1] + w, b[2] - w, b[3] - w], fill=rgb(fill))


def house(name, w, wall, roof, floors=1, sign=None, awning=None, door='#7a5232', dx=0):
    fh = 40 * floors + 12
    rh = 46
    H = fh + rh + 10

    def fn(d, W, h):
        x0, x1, y1 = 4, W - 5, h - 3
        y0 = y1 - fh
        box(d, [x0 + 4, y0, x1 - 4, y1], wall)
        d.rectangle([x0 + 5, y0 + 1, x1 - 5, y0 + 6], fill=shade(wall, .35))
        d.rectangle([x0 + 5, y1 - 7, x1 - 5, y1 - 1], fill=shade(wall, .22))
        d.polygon([(x0 - 3, y0 + 3), (x1 + 3, y0 + 3), (x1 - 7, y0 - rh), (x0 + 7, y0 - rh)], fill=INK)
        d.polygon([(x0 - 1, y0 + 1), (x1 + 1, y0 + 1), (x1 - 8, y0 - rh + 2), (x0 + 8, y0 - rh + 2)], fill=rgb(roof))
        for j in range(6):
            y = y0 - rh + 6 + j * 8
            k = 9 - 9 * (y - (y0 - rh)) / rh
            for x in range(int(x0 + k + 2 + j % 2 * 5), int(x1 - k - 4), 10):
                d.arc([x - 1, y - 6, x + 8, y + 2], 10, 170, fill=shade(roof, .3))
        d.line([(x0 + 8, y0 - rh + 2), (x1 - 8, y0 - rh + 2)], fill=light(roof, .35), width=2)
        cx = W // 2 + dx
        for f in range(floors):
            wy = y1 - 40 - f * 40
            for x in range(x0 + 16, x1 - 24, 30):
                if f == 0 and abs(x + 7 - cx) < 24:
                    continue
                box(d, [x - 1, wy, x + 15, wy + 19], '#fff6e0')
                d.rectangle([x + 1, wy + 2, x + 13, wy + 17], fill=rgb('#6aa8cc'))
                d.line([(x + 3, wy + 9), (x + 9, wy + 3)], fill=(210, 240, 250))
                d.line([(x + 7, wy + 2), (x + 7, wy + 17)], fill=rgb('#fff6e0'))
                d.rectangle([x - 1, wy + 19, x + 15, wy + 22], fill=rgb('#c8543a'))
                for q in range(3):
                    d.rectangle([x + 1 + q * 5, wy + 17, x + 3 + q * 5, wy + 19], fill=[(240, 90, 90), (255, 220, 90), (90, 180, 80)][q])
        box(d, [cx - 11, y1 - 32, cx + 11, y1], door)
        d.rectangle([cx - 8, y1 - 29, cx + 8, y1 - 18], fill=light(door, .25))
        d.rectangle([cx + 6, y1 - 14, cx + 8, y1 - 12], fill=(255, 220, 100))
        if awning:
            for i, x in enumerate(range(x0 + 8, x1 - 12, 10)):
                d.polygon([(x, y1 - 50), (x + 10, y1 - 50), (x + 10, y1 - 38), (x, y1 - 38)], fill=rgb(awning) if i % 2 else (255, 250, 240))
                d.pieslice([x, y1 - 42, x + 10, y1 - 34], 0, 180, fill=rgb(awning) if i % 2 else (255, 250, 240))
        if sign:
            box(d, [cx - 24, y1 - 66, cx + 24, y1 - 52], '#fff6e0')
            sign(d, cx, y1 - 59)
    return prop(name, w, H, (-w / 2 + 6, -fh * .72, w - 12, fh * .72), fn, False)


def s_ice(d, x, y):
    for i, c in enumerate(['#f7a8c0', '#fff0c0', '#9adcc0']):
        d.ellipse([x - 14 + i * 9, y - 4, x - 6 + i * 9, y + 4], fill=rgb(c), outline=INK)


def s_bread(d, x, y):
    d.ellipse([x - 12, y - 3, x + 12, y + 4], fill=rgb('#d8944a'), outline=INK)
    for i in (-5, 0, 5):
        d.line([(x + i, y - 2), (x + i + 2, y + 2)], fill=rgb('#fff0c0'))


def s_ball(d, x, y):
    d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=(255, 255, 255), outline=INK)
    d.rectangle([x - 1, y - 1, x + 1, y + 1], fill=INK)


def tree(name='albero', c='#4a9a4a', s=1.0):
    W, H = int(64 * s), int(80 * s)

    def fn(d, w, h):
        d.rectangle([w / 2 - 5 * s, h - 24 * s, w / 2 + 5 * s, h - 4], fill=INK)
        d.rectangle([w / 2 - 3 * s, h - 24 * s, w / 2 + 3 * s, h - 5], fill=rgb('#7a5232'))
        bl = [(0, -52, 26), (-14, -38, 18), (14, -38, 18), (0, -34, 20)]
        for g, cc in ((2, INK), (0, shade(c, .3))):
            for x, y, r in bl:
                d.ellipse([w / 2 + (x - r) * s - g + 1, h + (y - r) * s - g + 1, w / 2 + (x + r) * s + g - 1, h + (y + r) * s + g - 1], fill=cc)
        for x, y, r, k in ((-4, -54, 20, 0), (-13, -41, 12, 0), (10, -42, 11, 0), (-8, -60, 9, .28)):
            d.ellipse([w / 2 + (x - r) * s, h + (y - r) * s, w / 2 + (x + r) * s, h + (y + r) * s], fill=light(c, k) if k else rgb(c))
    return prop(name, W, H, (-9 * s, -10, 18 * s, 10), fn)


def palm():
    def fn(d, w, h):
        pts = [(w / 2 + 6 * math.sin(i / 9.0 * 1.6), h - 5 - i * 6) for i in range(10)]
        d.line(pts, fill=INK, width=9)
        d.line(pts, fill=rgb('#a87a48'), width=6)
        for p in pts[::2]:
            d.line([(p[0] - 3, p[1]), (p[0] + 3, p[1])], fill=shade('#a87a48', .3))
        tx, ty = pts[-1]
        for a in (195, 160, 225, 270, 315, 345, 20):
            q = [(tx + math.cos(math.radians(a)) * r, ty + math.sin(math.radians(a)) * r * .7 + (r / 30.0) ** 2 * 11) for r in range(0, 34, 4)]
            d.line(q, fill=INK, width=9)
            d.line(q, fill=rgb('#3f9a52'), width=6)
            d.line(q, fill=rgb('#7acc62'), width=2)
    return prop('palma', 76, 92, (-7, -9, 14, 9), fn)


def bush(name='siepe', w=46, c='#3f8f4a'):
    def fn(d, W, h):
        for g, cc in ((0, INK), (2, rgb(c))):
            for x in range(10, W - 6, 11):
                d.ellipse([x - 10 + g, 2 + g, x + 10 - g, h - 3 - g], fill=cc)
        for x in range(8, W - 8, 11):
            d.ellipse([x - 4, 5, x + 3, 11], fill=light(c, .28))
        r = random.Random(W)
        for _ in range(W // 9):
            x = r.randrange(6, W - 8)
            y = r.randrange(8, h - 8)
            d.rectangle([x, y, x + 2, y + 2], fill=r.choice([(255, 210, 220), (255, 240, 160)]))
    return prop(name, w, 28, (-w / 2 + 2, -14, w - 4, 13), fn, False)


def fountain():
    def fn(d, w, h):
        d.ellipse([2, h - 52, w - 3, h - 2], fill=INK)
        d.ellipse([4, h - 50, w - 5, h - 6], fill=rgb('#d8d4cc'))
        d.ellipse([11, h - 46, w - 12, h - 13], fill=shade('#d8d4cc', .4))
        d.ellipse([13, h - 43, w - 14, h - 14], fill=rgb('#5ab8e0'))
        for r in (28, 18):
            d.arc([w / 2 - r, h - 28 - r * .4, w / 2 + r, h - 28 + r * .4], 0, 360, fill=(200, 240, 250))
        box(d, [w / 2 - 6, h - 66, w / 2 + 6, h - 26], '#c8c4bc')
        d.ellipse([w / 2 - 20, h - 72, w / 2 + 20, h - 58], fill=INK)
        d.ellipse([w / 2 - 18, h - 71, w / 2 + 18, h - 61], fill=rgb('#e8e4dc'))
        d.ellipse([w / 2 - 9, h - 92, w / 2 + 9, h - 72], fill=INK)
        d.ellipse([w / 2 - 7, h - 90, w / 2 + 7, h - 74], fill=(250, 250, 250))
        d.polygon([(w / 2 - 3, h - 84), (w / 2 + 3, h - 84), (w / 2 + 2, h - 79), (w / 2 - 2, h - 79)], fill=INK)
        for s in (-1, 1):
            d.arc([w / 2 + s * 20 - 13, h - 68, w / 2 + s * 20 + 13, h - 14], 180 if s > 0 else 270, 270 if s < 0 else 360, fill=(220, 246, 255), width=2)
    return prop('fontana', 104, 96, (-49, -44, 98, 40), fn, False)


def bench():
    def fn(d, w, h):
        for y in (4, 10):
            box(d, [2, y, w - 3, y + 6], '#b07a42')
        box(d, [0, 17, w - 1, 23], '#c8905a')
        for x in (5, w - 9):
            d.rectangle([x, 23, x + 3, h - 2], fill=INK)
    return prop('panchina', 44, 30, (-21, -12, 42, 11), fn)


def lamp():
    def fn(d, w, h):
        d.rectangle([w / 2 - 2, 14, w / 2 + 2, h - 3], fill=INK)
        d.rectangle([w / 2 - 5, h - 7, w / 2 + 5, h - 2], fill=INK)
        d.polygon([(w / 2 - 7, 15), (w / 2 + 7, 15), (w / 2 + 5, 3), (w / 2 - 5, 3)], fill=INK)
        d.polygon([(w / 2 - 5, 13), (w / 2 + 5, 13), (w / 2 + 3, 5), (w / 2 - 3, 5)], fill=(255, 240, 160))
    return prop('lampione', 20, 70, (-5, -7, 10, 6), fn)


def signpost(name='cartello'):
    def fn(d, w, h):
        d.rectangle([w / 2 - 2, 10, w / 2 + 2, h - 2], fill=INK)
        d.rectangle([w / 2 - 1, 10, w / 2 + 1, h - 3], fill=rgb('#8a5a32'))
        box(d, [1, 2, w - 2, 20], '#d8a868')
        for y in (7, 11, 15):
            d.line([(6, y), (w - 8 - y % 4 * 2, y)], fill=rgb('#7a5232'))
    return prop(name, 36, 38, (-6, -6, 12, 5), fn)


def bus():
    def fn(d, w, h):
        d.rounded_rectangle([2, 6, w - 3, h - 10], 9, fill=INK)
        d.rounded_rectangle([4, 8, w - 5, h - 12], 8, fill=rgb('#f07a20'))
        d.rectangle([4, h - 36, w - 5, h - 26], fill=(255, 255, 255))
        d.rectangle([5, h - 25, w - 6, h - 14], fill=rgb('#1d2f6b'))
        for x in range(14, w - 44, 27):
            box(d, [x, 14, x + 22, 36], '#8ad0ee')
            d.line([(x + 4, 30), (x + 14, 17)], fill=(220, 246, 255), width=2)
        box(d, [w - 34, 14, w - 8, 40], '#8ad0ee')
        box(d, [w - 60, 14, w - 40, h - 13], '#fff0d0')
        d.line([(w - 50, 16), (w - 50, h - 14)], fill=INK)
        for x in (28, w - 32):
            d.ellipse([x - 12, h - 25, x + 12, h - 1], fill=INK)
            d.ellipse([x - 5, h - 18, x + 5, h - 8], fill=rgb('#c8ccd8'))
        s_ball(d, 40, h - 31)
    return prop('pullman', 170, 78, (-82, -34, 164, 32), fn)


def goal_side(flip):
    def fn(d, w, h):
        for i in range(3, w - 2, 5):
            d.line([(i, 10), (i, h - 4)], fill=(214, 226, 226))
        for j in range(12, h - 2, 5):
            d.line([(3, j), (w - 4, j)], fill=(214, 226, 226))
        x = w - 7 if flip else 2
        d.rectangle([2, 6, w - 3, 9], fill=(170, 180, 190))
        d.rectangle([2, h - 7, w - 3, h - 4], fill=(170, 180, 190))
        d.rectangle([x - 1, 0, x + 5, h - 1], fill=INK)
        d.rectangle([x, 1, x + 4, h - 2], fill=(255, 255, 255))
    return prop('porta_sx' if flip else 'porta_dx', 34, 112, (-17, -104, 34, 102), fn, False)


def cone():
    def fn(d, w, h):
        d.polygon([(1, h - 2), (w - 2, h - 2), (w / 2, 0)], fill=INK)
        d.polygon([(3, h - 3), (w - 4, h - 3), (w / 2, 3)], fill=rgb('#f07a20'))
        d.line([(5, h - 7), (w - 6, h - 7)], fill=(255, 255, 255), width=2)
    return prop('cono', 15, 17, None, fn)


def ballcart():
    def fn(d, w, h):
        for x, y in ((12, 10), (24, 7), (36, 10), (18, 14), (30, 14)):
            d.ellipse([x - 6, y - 6, x + 6, y + 6], fill=INK)
            d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=(252, 252, 252))
            d.rectangle([x - 1, y - 1, x + 1, y + 1], fill=INK)
        d.rectangle([3, 17, w - 4, h - 8], outline=INK, width=2)
        for x in range(8, w - 5, 6):
            d.line([(x, 18), (x, h - 9)], fill=rgb('#6a7a9a'))
        for x in (9, w - 10):
            d.ellipse([x - 4, h - 9, x + 4, h - 1], fill=INK)
    return prop('palloni', 48, 40, (-22, -20, 44, 18), fn)


def lighthouse():
    def fn(d, w, h):
        cx = w / 2
        d.ellipse([4, h - 34, w - 5, h - 2], fill=INK)
        d.ellipse([6, h - 32, w - 7, h - 5], fill=rgb('#a8a4a0'))
        d.polygon([(cx - 27, h - 18), (cx + 27, h - 18), (cx + 17, 46), (cx - 17, 46)], fill=INK)
        for i in range(6):
            y0, y1 = 48 + i * (h - 68) / 6, 48 + (i + 1) * (h - 68) / 6
            k = lambda y: 15 + 10 * (y - 48) / (h - 68)
            c = '#f4f2ee' if i % 2 else '#d8443a'
            d.polygon([(cx - k(y0), y0), (cx + k(y0), y0), (cx + k(y1), y1), (cx - k(y1), y1)], fill=rgb(c))
            d.polygon([(cx + k(y0) * .4, y0), (cx + k(y0), y0), (cx + k(y1), y1), (cx + k(y1) * .4, y1)], fill=shade(c, .2))
        box(d, [cx - 9, h - 44, cx + 9, h - 17], '#5a4030')
        box(d, [cx - 23, 40, cx + 23, 48], '#4a5068')
        box(d, [cx - 13, 18, cx + 13, 41], '#ffe88a')
        d.line([(cx, 18), (cx, 40)], fill=INK)
        d.polygon([(cx - 18, 19), (cx + 18, 19), (cx, 1)], fill=INK)
        d.polygon([(cx - 14, 17), (cx + 14, 17), (cx, 4)], fill=rgb('#d8443a'))
    return prop('faro', 90, 220, (-40, -30, 80, 27), fn, False)


def boat(name, c):
    def fn(d, w, h):
        d.polygon([(2, h - 24), (w - 3, h - 24), (w - 14, h - 4), (14, h - 4)], fill=INK)
        d.polygon([(6, h - 22), (w - 7, h - 22), (w - 16, h - 6), (16, h - 6)], fill=rgb(c))
        d.line([(8, h - 18), (w - 10, h - 18)], fill=(255, 255, 255), width=2)
        d.rectangle([w / 2 - 1, 2, w / 2 + 1, h - 24], fill=INK)
        d.polygon([(w / 2 + 3, 4), (w / 2 + 3, h - 28), (w - 12, h - 28)], fill=(255, 250, 235), outline=INK)
        d.arc([10, h - 10, w - 10, h + 4], 180, 360, fill=(230, 246, 255))
    return prop(name, 72, 62, (-34, -24, 68, 22), fn, False)


def ferry():
    def fn(d, w, h):
        d.polygon([(2, h - 40), (w - 3, h - 40), (w - 20, h - 6), (18, h - 6)], fill=INK)
        d.polygon([(6, h - 38), (w - 8, h - 38), (w - 22, h - 8), (20, h - 8)], fill=rgb('#f4f4f8'))
        d.polygon([(14, h - 20), (w - 17, h - 20), (w - 22, h - 8), (20, h - 8)], fill=rgb('#2f6fd0'))
        box(d, [34, h - 74, w - 50, h - 39], '#ffffff')
        for x in range(42, w - 62, 20):
            box(d, [x, h - 66, x + 13, h - 52], '#8ad0ee')
        box(d, [60, h - 96, w - 90, h - 73], '#f0f0f4')
        box(d, [68, h - 91, w - 98, h - 80], '#8ad0ee')
        box(d, [w - 84, h - 108, w - 64, h - 73], '#f07a20')
        d.rectangle([w - 83, h - 104, w - 65, h - 99], fill=(255, 255, 255))
        d.arc([10, h - 12, w - 12, h + 6], 180, 360, fill=(230, 246, 255), width=2)
    return prop('traghetto', 210, 114, (-96, -40, 192, 36), fn, False)


def umbrella(name, c):
    def fn(d, w, h):
        d.rectangle([w / 2 - 1, 18, w / 2 + 1, h - 3], fill=INK)
        d.pieslice([1, 1, w - 2, 46], 180, 360, fill=INK)
        for i in range(6):
            d.pieslice([3, 3, w - 4, 44], 180 + i * 30, 210 + i * 30, fill=rgb(c) if i % 2 else (255, 250, 240))
        box(d, [w / 2 + 4, h - 10, w - 4, h - 3], c)
    return prop(name, 52, 52, (-5, -7, 10, 6), fn)


def stall(name, c):
    def fn(d, w, h):
        for x in (6, w - 9):
            d.rectangle([x, 18, x + 3, h - 3], fill=INK)
        box(d, [3, h - 28, w - 4, h - 3], '#c8905a')
        r = random.Random(ord(c[1]))
        for x in range(9, w - 12, 9):
            d.ellipse([x, h - 36, x + 8, h - 27], fill=rgb(r.choice(['#e0503a', '#ffd24a', '#7acc62', '#5ab8e0', '#e88aa8'])), outline=INK)
        for i, x in enumerate(range(1, w - 8, 10)):
            d.rectangle([x, 4, x + 9, 20], fill=rgb(c) if i % 2 else (255, 250, 240))
            d.pieslice([x, 14, x + 9, 25], 0, 180, fill=rgb(c) if i % 2 else (255, 250, 240))
        d.line([(1, 3), (w - 8, 3)], fill=INK, width=2)
    return prop(name, 82, 66, (-38, -24, 76, 22), fn)


def flag(name, c, t):
    def fn(d, w, h):
        d.rectangle([5, 2, 7, h - 2], fill=INK)
        d.polygon([(8, 4), (w - 2, 8), (w - 6, 15), (w - 2, 23), (8, 26)], fill=INK)
        d.polygon([(8, 6), (w - 5, 9), (w - 8, 15), (w - 5, 21), (8, 24)], fill=rgb(c))
        d.ellipse([13, 10, 22, 19], fill=rgb(t))
    return prop(name, 40, 74, (-16, -6, 7, 5), fn)


def crate():
    def fn(d, w, h):
        box(d, [1, 3, w - 2, h - 2], '#c8905a')
        d.line([(4, 7), (w - 5, h - 5)], fill=rgb('#8a5a32'), width=2)
        d.line([(w - 5, 7), (4, h - 5)], fill=rgb('#8a5a32'), width=2)
    return prop('cassa', 30, 28, (-14, -18, 28, 17), fn)


def school():
    def fn(d, w, h):
        y1 = h - 3
        box(d, [6, 60, w - 7, y1], '#f0e2c4')
        d.polygon([(0, 64), (w - 1, 64), (w - 14, 26), (13, 26)], fill=INK)
        d.polygon([(3, 62), (w - 4, 62), (w - 15, 28), (15, 28)], fill=rgb('#c8543a'))
        for j in range(4):
            for x in range(18 + j % 2 * 6, w - 20, 12):
                d.arc([x, 26 + j * 9, x + 11, 35 + j * 9], 10, 170, fill=shade('#c8543a', .3))
        cx = w // 2
        box(d, [cx - 36, 34, cx + 36, y1], '#e4d2ae')
        d.polygon([(cx - 46, 37), (cx + 46, 37), (cx, 2)], fill=INK)
        d.polygon([(cx - 41, 35), (cx + 41, 35), (cx, 5)], fill=rgb('#d8644a'))
        d.ellipse([cx - 14, 42, cx + 14, 70], fill=INK)
        d.ellipse([cx - 12, 44, cx + 12, 68], fill=(255, 255, 255))
        d.line([(cx, 56), (cx, 48)], fill=INK, width=2)
        d.line([(cx, 56), (cx + 6, 59)], fill=INK, width=2)
        for y in (78, 112):
            for x in list(range(20, cx - 50, 32)) + list(range(cx + 48, w - 34, 32)):
                box(d, [x, y, x + 20, y + 22], '#7ab8d8')
                d.line([(x + 10, y + 1), (x + 10, y + 21)], fill=(255, 255, 255), width=2)
        box(d, [cx - 20, y1 - 44, cx + 20, y1], '#7a5232')
        d.line([(cx, y1 - 43), (cx, y1)], fill=INK)
        box(d, [cx - 28, 76, cx + 28, 90], '#1d2f6b')
        for i in range(-2, 3):
            s = 3
            d.rectangle([cx + i * 9 - 2, 81, cx + i * 9 + s, 85], fill=(255, 220, 110))
        d.rectangle([cx - 28, y1 - 3, cx + 28, h - 1], fill=rgb('#b8b0a4'))
    return prop('scuola', 480, 160, (-234, -80, 468, 78), fn, False)


def stadium():
    def fn(d, w, h):
        d.rounded_rectangle([0, 20, w - 1, h - 1], 40, fill=INK)
        d.rounded_rectangle([3, 23, w - 4, h - 3], 38, fill=rgb('#e4e6f0'))
        r = random.Random(3)
        im2 = [30, 46, w - 30, 92]
        d.rectangle([im2[0] - 3, im2[1] - 3, im2[2] + 3, im2[3] + 5], fill=INK)
        crowd(d, 46, 92, r, False, 32, w - 32)
        for x in range(26, w - 40, 58):
            box(d, [x, 108, x + 44, h - 4], '#c8cce0')
            d.pieslice([x + 6, 118, x + 38, 158], 180, 360, fill=rgb('#4a5a9a'))
            d.rectangle([x + 6, 138, x + 38, h - 5], fill=rgb('#4a5a9a'))
            d.rectangle([x + 20, 122, x + 23, h - 5], fill=rgb('#c8cce0'))
        cx = w // 2
        box(d, [cx - 80, 90, cx + 80, h - 3], '#6a3a9a')
        d.rectangle([cx - 78, 92, cx + 78, 96], fill=rgb('#ffd84a'))
        d.rectangle([cx - 34, h - 62, cx + 34, h - 4], fill=INK)
        d.rectangle([cx - 31, h - 59, cx + 31, h - 4], fill=rgb('#2a1f4a'))
        d.rectangle([cx - 24, h - 44, cx + 24, h - 4], fill=rgb('#4fae48'))
        for k in range(5):
            X = cx + (k - 2) * 26
            star(d, X, 118 - (4 - abs(k - 2) * 2) * 2, 10 if k == 2 else 7, '#ffd84a')
        for x in (60, w - 60, 200, w - 200):
            d.rectangle([x - 2, 14, x + 2, 48], fill=INK)
            box(d, [x - 22, 0, x + 22, 17], '#5a6278')
            for i in range(5):
                for j in range(2):
                    d.rectangle([x - 18 + i * 8, 3 + j * 7, x - 14 + i * 8, 7 + j * 7], fill=(255, 255, 210))
    return prop('stadio', 700, 220, (-346, -120, 692, 116), fn, False)


def star(d, x, y, r, c):
    pts = [(x + math.cos(math.radians(-90 + i * 36)) * r * (1 if i % 2 == 0 else .45), y + math.sin(math.radians(-90 + i * 36)) * r * (1 if i % 2 == 0 else .45)) for i in range(10)]
    d.polygon(pts, fill=rgb(c))


def indoor(name, w, h, fn, foot=True):
    return prop(name, w, h, (-w / 2, -h * .55, w, h * .55) if foot is True else foot, fn, False)


def f_bed(d, w, h):
    box(d, [1, 1, w - 2, h - 2], '#8a5a32')
    box(d, [4, 10, w - 5, h - 5], '#2f6fd0')
    box(d, [8, 5, w - 9, 22], '#ffffff')
    s_ball(d, w // 2, h // 2 + 12)


def f_table(d, w, h):
    for x in (6, w - 11):
        d.rectangle([x, h - 16, x + 5, h - 2], fill=INK)
    box(d, [1, 4, w - 2, h - 13], '#c8905a')
    d.rectangle([w / 2 - 18, 5, w / 2 + 18, h - 14], fill=rgb('#e0503a'))
    for x in (w / 2 - 30, w / 2, w / 2 + 30):
        d.ellipse([x - 9, 8, x + 9, 20], fill=(255, 255, 255), outline=INK)
        d.ellipse([x - 5, 9, x + 5, 16], fill=rgb('#d8944a'))


def f_kitchen(d, w, h):
    box(d, [1, 14, w - 2, h - 2], '#f4ead0')
    box(d, [0, 10, w - 1, 20], '#a8a4a0')
    for x in range(8, w - 30, 36):
        box(d, [x, 26, x + 28, h - 6], '#9ac8b0')
    d.ellipse([w - 40, 2, w - 16, 18], fill=INK)
    d.ellipse([w - 38, 3, w - 18, 15], fill=rgb('#d8443a'))


def f_photo(d, w, h):
    box(d, [0, 0, w - 1, h - 1], '#c89a42', 2)
    d.rectangle([4, 4, w - 5, h - 5], fill=rgb('#e8d8b0'))
    for x, c in ((w / 2 - 6, '#a86a3a'), (w / 2 + 6, '#5a4a4a')):
        d.ellipse([x - 4, 8, x + 4, 16], fill=rgb(c))
        d.rectangle([x - 5, 16, x + 5, h - 6], fill=rgb('#c07a3a'))


def f_lockers(d, w, h):
    for i, x in enumerate(range(0, w - 25, 26)):
        c = '#f07a20' if i % 2 == 0 else '#1d2f6b'
        box(d, [x, 0, x + 26, h - 2], c)
        for j in range(3):
            d.line([(x + 6, 8 + j * 4), (x + 19, 8 + j * 4)], fill=shade(c, .5))
        d.rectangle([x + 20, h // 2, x + 22, h // 2 + 6], fill=(235, 235, 240))


def f_board(d, w, h):
    box(d, [0, 0, w - 1, h - 1], '#8a5a32', 2)
    d.rectangle([4, 4, w - 5, h - 5], fill=rgb('#2f7a4a'))
    d.rectangle([8, 7, w - 9, h - 8], outline=(230, 245, 230))
    d.line([(w / 2, 7), (w / 2, h - 8)], fill=(230, 245, 230))
    for x, y in ((18, 14), (26, 26), (34, 16), (w - 24, 24)):
        d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(255, 220, 90))
    d.line([(26, 26), (w - 26, 13)], fill=(255, 160, 120), width=2)


def cat(d, w, h):
    d.arc([w - 14, 2, w - 2, 18], 200, 90, fill=INK, width=4)
    d.ellipse([6, 8, w - 7, h - 1], fill=INK)
    d.ellipse([8, 10, w - 9, h - 3], fill=rgb('#e8944a'))
    d.polygon([(2, 1), (8, 5), (12, 5), (17, 1), (18, 12), (10, 17), (1, 12)], fill=INK)
    d.polygon([(4, 4), (8, 7), (12, 7), (15, 4), (16, 11), (10, 15), (3, 11)], fill=rgb('#f0a45a'))
    d.point([(7, 10), (13, 10)], fill=INK)


def figurina(d, w, h):
    box(d, [2, 1, w - 3, h - 2], '#fff6e0')
    star(d, w / 2, h / 2, 6, '#f0a020')


# --- zone ------------------------------------------------------------------
A = {}


def area(key, name, w, h, music, bg):
    A[key] = dict(name=name, w=w, h=h, music=music, bg=bg, solids=[], props=[], exits=[], water=[])
    return A[key]


def put(a, name, x, y):
    a['props'].append([name, x, y])


def walls(a, *rs):
    a['solids'] += [list(r) for r in rs]


def leave(a, r, to, x, y, d, need=''):
    a['exits'].append(dict(r=list(r), to=to, x=x, y=y, dir=d, need=need))


def border(a, gaps, seed=1):
    """Alberi e siepi ai bordi; gaps = (lato, da, a) lasciati liberi."""
    w, h = a['w'], a['h']
    r = random.Random(seed)
    free = lambda s, v: any(g[0] == s and g[1] - 34 < v < g[2] + 34 for g in gaps)
    for x in range(20, w, 46):
        for s, y in (('n', 44), ('s', h + 16)):
            if not free(s, x):
                put(a, tree('albero' if r.random() < .7 else 'albero2', '#4a9a4a' if r.random() < .7 else '#5aa03a'), x + r.randrange(-5, 6), y + r.randrange(-4, 5))
    for y in range(90, h - 10, 46):
        for s, x in (('w', 14), ('e', w - 14)):
            if not free(s, y):
                put(a, tree(), x, y)
    for s, (x, y, dw, dh) in dict(n=(0, -40, w, 86), s=(0, h - 14, w, 60), w=(-40, 0, 66, h), e=(w - 26, 0, 66, h)).items():
        g = sorted((q[1], q[2]) for q in gaps if q[0] == s)
        cur = 0
        end = w if s in 'ns' else h
        for p, q in g + [(end, end)]:
            if p > cur:
                walls(a, (cur, y, p - cur, dh) if s in 'ns' else (x, cur, dw, p - cur))
            cur = q


def paese():
    a = area('paese', 'Porto Sereno', 1280, 900, 'town', 'town_day')
    im = grass(1280, 900, 1)
    S1, S2 = '#dccba8', '#c4b08e'
    tiles(im, (576, 0, 704, 900), S1, S2)
    tiles(im, (60, 400, 1220, 530), S1, S2, seed=3)
    tiles(im, (60, 780, 1220, 850), S1, S2, seed=4)
    tiles(im, (470, 310, 810, 640), '#e8d8b8', '#d0b890', 18, 9, 5, shape='round')
    d = ImageDraw.Draw(im)
    for x, y in ((330, 345), (150, 345), (1140, 345), (800, 345), (965, 345)):
        tiles(im, (x - 16, y - 14, x + 16, 402), S1, S2, 16, 8, x, None)
    for x in (170, 350, 930, 1110):
        tiles(im, (x - 16, 740, x + 16, 782), S1, S2, 16, 8, x, None)
    im.save(OUT + 'g_paese.png')
    put(a, house('casa1', 130, '#f2c9a0', '#b8482e', 2), 150, 336)
    put(a, house('casa_nonna', 150, '#fff0d0', '#d8644a', 1, None, None, '#3f7ab0'), 330, 336)
    put(a, house('bar', 140, '#e8a088', '#a84a3a', 2, s_bread, '#3a9a60'), 800, 336)
    put(a, house('gelateria', 140, '#f8e0ec', '#d0688a', 1, s_ice, '#e88aa8'), 965, 336)
    put(a, house('casa2', 130, '#dfe8ee', '#4a6aa0', 2), 1140, 336)
    put(a, house('casa3', 150, '#f0dc90', '#c8543a', 1), 170, 744)
    put(a, house('casa4', 140, '#f0b8a8', '#8a5a9a', 2), 350, 744)
    put(a, house('negozio', 160, '#cfe6d8', '#3a7a6a', 1, s_ball, '#f07a20'), 930, 744)
    put(a, house('casa1', 130, '#f2c9a0', '#b8482e', 2), 1110, 744)
    put(a, fountain(), 640, 500)
    put(a, bus(), 1010, 468)
    for x, y in ((520, 400), (760, 400), (520, 590), (760, 590)):
        put(a, lamp(), x, y)
    for x, y in ((530, 470), (240, 416), (1090, 580), (250, 800)):
        put(a, bench(), x, y)
    for x in (430, 490):
        put(a, tree(), x, 300)
    for x, y in ((80, 610), (250, 600), (460, 720), (820, 700), (1210, 600), (480, 830)):
        put(a, tree('albero2', '#5aa03a'), x, y)
    for x, y in ((400, 350), (250, 350), (720, 350), (1050, 350), (270, 756), (450, 756), (830, 756), (1030, 756)):
        put(a, bush(), x, y)
    put(a, signpost(), 560, 60)
    put(a, crate(), 885, 350)
    border(a, [('n', 576, 704), ('s', 576, 704)], 1)
    leave(a, (576, -30, 128, 40), 'scuola', 640, 850, 'up')
    leave(a, (576, 886, 128, 40), 'porto', 640, 60, 'down')
    leave(a, (316, 336, 28, 9), 'casa', 240, 270, 'up')


def scuola():
    a = area('scuola', 'Scuola e campo', 1280, 900, 'hub', 'school_day')
    im = grass(1280, 900, 2)
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = 60, 400, 560, 780
    for i in range(10):
        im.paste(noise_tex(50, y1 - y0 + 40, '#58b04c' if i % 2 else '#4aa142', .03, i, 3), (x0 + i * 50, y0 - 20))
    c = (240, 248, 236)
    d.rectangle([x0, y0, x1, y1], outline=c, width=3)
    d.line([(310, y0), (310, y1)], fill=c, width=3)
    d.ellipse([255, 535, 365, 645], outline=c, width=3)
    d.rectangle([x0, 510, x0 + 70, 670], outline=c, width=3)
    d.rectangle([x1 - 70, 510, x1, 670], outline=c, width=3)
    S1, S2 = '#dccba8', '#c4b08e'
    tiles(im, (590, 230, 690, 900), S1, S2, seed=7)
    tiles(im, (420, 262, 1180, 330), S1, S2, seed=8)
    tiles(im, (944, 330, 976, 470), S1, S2, 16, 8, 9, None)
    tiles(im, (686, 496, 1000, 536), S1, S2, seed=10)
    im.save(OUT + 'g_scuola.png')
    put(a, school(), 640, 262)
    put(a, house('spogliatoio', 170, '#f0e8d8', '#1d2f6b', 1, s_ball, None, '#f07a20'), 960, 480)
    put(a, goal_side(True), 62, 646)
    put(a, goal_side(False), 560, 646)
    put(a, ballcart(), 440, 392)
    for i in range(5):
        put(a, cone(), 160 + i * 36, 470 + (i % 2) * 14)
    for x, y in ((240, 392), (780, 420), (780, 580), (1140, 560)):
        put(a, bench(), x, y)
    for x, y in ((360, 280), (300, 250), (220, 300), (120, 260), (920, 250), (1000, 240), (1210, 260), (760, 700), (860, 640), (980, 720), (1100, 660), (1200, 760), (840, 800), (1060, 820)):
        put(a, tree('albero' if x % 3 else 'albero2', '#4a9a4a' if x % 3 else '#5aa03a'), x, y)
    for x in (740, 800, 1110, 1170):
        put(a, bush(), x, 488)
    for x, y in ((575, 380), (705, 380), (575, 840), (705, 840)):
        put(a, lamp(), x, y)
    put(a, signpost(), 712, 460)
    border(a, [('s', 590, 690)], 2)
    leave(a, (590, 886, 100, 40), 'paese', 640, 50, 'down')
    leave(a, (946, 480, 28, 9), 'spogliatoio', 240, 270, 'up')


def porto():
    a = area('porto', 'Porto e spiaggia', 1300, 900, 'town', 'town_day')
    im = grass(1300, 900, 3)
    d = ImageDraw.Draw(im)
    water(im, (0, 500, 1300, 900), False)
    sand(im, (0, 300, 530, 580))
    for x in range(0, 530, 6):
        q = int(4 * math.sin(x / 23) + 3 * math.sin(x / 9))
        d.rectangle([x, 296 + q, x + 6, 304], fill=rgb('#f0dca0'))
    water(im, (0, 580, 530, 900))
    d.rectangle([820, 486, 1300, 516], fill=INK)
    r = random.Random(3)
    for x in range(822, 1300, 22):
        d.rounded_rectangle([x, 484 + r.randrange(5), x + 20, 514], 6, fill=mix('#a8a4a0', '#7a7a84', r.random()))
    tiles(im, (590, 0, 690, 260), '#dccba8', '#c4b08e')
    tiles(im, (520, 250, 830, 610), '#c8c4bc', '#b0aca8', 26, 13, 9, '#6a6a74')
    tiles(im, (826, 330, 1130, 380), '#dccba8', '#c4b08e', seed=11)
    planks(im, (590, 612, 690, 790))
    im.save(OUT + 'g_porto.png')
    a['water'] = [[0, 600, 580, 300], [700, 624, 600, 276], [840, 524, 460, 100]]
    walls(a, (0, 588, 588, 312), (692, 612, 608, 288), (588, 782, 110, 118), (820, 486, 480, 130))
    put(a, lighthouse(), 1090, 290)
    put(a, ferry(), 810, 790)
    put(a, boat('barca1', '#d8443a'), 440, 720)
    put(a, boat('barca2', '#2f9e5b'), 220, 780)
    put(a, boat('barca1', '#d8443a'), 1060, 720)
    put(a, umbrella('ombrellone1', '#e0503a'), 110, 420)
    put(a, umbrella('ombrellone2', '#2f8fc0'), 200, 370)
    put(a, umbrella('ombrellone1', '#e0503a'), 480, 390)
    for x, y in ((60, 340), (520, 300)):
        put(a, palm(), x, y)
    put(a, house('casa_pesca', 150, '#cfe2ee', '#3a6a9a', 1), 420, 262)
    put(a, house('casa3', 150, '#f0dc90', '#c8543a', 1), 230, 262)
    for x, y in ((790, 300), (760, 300), (775, 278), (550, 580), (800, 590)):
        put(a, crate(), x, y)
    for x, y in ((570, 360), (780, 440)):
        put(a, lamp(), x, y)
    for x, y in ((880, 260), (960, 230), (1200, 240), (1230, 420), (900, 440), (760, 200), (820, 150), (980, 130), (1150, 120)):
        put(a, tree(), x, y)
    put(a, bench(), 980, 440)
    put(a, signpost(), 712, 130)
    border(a, [('n', 590, 690), ('w', 280, 900), ('s', 0, 1300), ('e', 470, 900)], 3)
    walls(a, (-40, 280, 50, 620), (1290, 470, 50, 430))
    leave(a, (590, -30, 100, 40), 'paese', 640, 850, 'up')
    leave(a, (590, 764, 100, 30), 'isola', 640, 770, 'up', 'viaggio|fine')


def isola():
    a = area('isola', 'Isola delle Stelle', 1300, 900, 'island', 'island_day')
    im = grass(1300, 900, 4, '#6cc05a')
    d = ImageDraw.Draw(im)
    sand(im, (0, 690, 1300, 900))
    sand(im, (960, 540, 1300, 700), 4)
    for x in range(0, 960, 6):
        q = int(4 * math.sin(x / 23) + 3 * math.sin(x / 9))
        d.rectangle([x, 686 + q, x + 6, 694], fill=rgb('#f0dca0'))
    for y in range(540, 700, 6):
        q = int(5 * math.sin(y / 19))
        d.rectangle([954 + q, y, 962, y + 6], fill=rgb('#f0dca0'))
    water(im, (0, 800, 1300, 900))
    tiles(im, (240, 256, 1130, 330), '#e6e0f0', '#cfc6e0', 24, 12, 3, '#8a80a8')
    tiles(im, (400, 326, 880, 660), '#e6e0f0', '#cfc6e0', 24, 12, 4, '#8a80a8')
    tiles(im, (250, 480, 410, 590), '#e6e0f0', '#cfc6e0', 24, 12, 5, '#8a80a8')
    tiles(im, (590, 656, 690, 780), '#e6e0f0', '#cfc6e0', 24, 12, 6, '#8a80a8')
    star(d, 640, 450, 78, '#6a3a9a')
    star(d, 640, 450, 66, '#ffd84a')
    star(d, 640, 450, 30, '#fff6c0')
    planks(im, (590, 780, 690, 880), 8)
    im.save(OUT + 'g_isola.png')
    a['water'] = [[0, 820, 580, 80], [700, 820, 600, 80]]
    walls(a, (0, 804, 588, 96), (692, 804, 608, 96), (588, 872, 110, 40))
    put(a, stadium(), 650, 262)
    put(a, ferry(), 810, 890)
    put(a, house('hotel', 190, '#fff0d8', '#6a3a9a', 2, None, '#ffd84a'), 170, 490)
    put(a, stall('banco1', '#e0503a'), 460, 640)
    put(a, stall('banco2', '#2f8fc0'), 830, 640)
    for i, (k, c, t) in enumerate((('tor', '#b81e5e', '#ffd24a'), ('lup', '#eef2f8', '#2a5ab0'), ('com', '#f07a20', '#ffffff'), ('dra', '#12806a', '#ffe08a'), ('gia', '#b8d82a', '#1a5a34'), ('ecl', '#2e2458', '#ffcf5a'))):
        put(a, flag('band_' + k, c, t), 430 + i * 88, 352)
    for x, y in ((70, 300), (180, 260), (250, 640), (120, 640), (60, 760), (330, 760), (500, 770), (780, 770), (960, 760), (1220, 740), (1240, 600), (1180, 420), (1060, 440), (960, 420), (1240, 300)):
        put(a, palm(), x, y)
    put(a, umbrella('ombrellone2', '#2f8fc0'), 1000, 620)
    put(a, umbrella('ombrellone1', '#e0503a'), 1180, 660)
    for x, y in ((420, 420), (860, 420), (420, 600), (860, 600)):
        put(a, lamp(), x, y)
    for x, y in ((470, 440), (815, 440)):
        put(a, bench(), x, y)
    for x in (300, 350, 940, 990):
        put(a, bush(), x, 380)
    put(a, signpost(), 712, 740)
    border(a, [('s', 0, 1300), ('w', 560, 900), ('e', 520, 900)], 4)
    walls(a, (-40, 540, 46, 360), (1294, 500, 46, 400))
    leave(a, (590, 850, 100, 24), 'porto', 640, 740, 'up')


def room(key, name, bg, floor, wall, music, back):
    a = area(key, name, 480, 320, music, bg)
    im = Image.new('RGB', (480, 320), rgb('#0c1230'))
    d = ImageDraw.Draw(im)
    d.rectangle([10, 6, 469, 300], fill=INK)
    d.rectangle([14, 10, 465, 96], fill=rgb(wall))
    d.rectangle([14, 88, 465, 96], fill=shade(wall, .35))
    im.paste(floor, (14, 97), floor.convert('L').point(lambda v: 255))
    d.rectangle([208, 286, 272, 300], fill=rgb('#c8543a'))
    d.rectangle([212, 288, 268, 299], outline=(255, 220, 150))
    walls(a, (0, 0, 480, 112), (0, 0, 20, 320), (460, 0, 20, 320), (0, 296, 208, 30), (272, 296, 208, 30))
    leave(a, (208, 290, 64, 30), *back)
    return a, im, d


def casa():
    f = Image.new('RGB', (452, 200))
    d = ImageDraw.Draw(f)
    r = random.Random(2)
    for y in range(0, 200, 12):
        for x in range(-(y // 12 % 3) * 30, 452, 90):
            d.rectangle([x, y, x + 88, y + 10], fill=mix('#d0a06a', '#b8864e', r.random()))
    a, im, d = room('casa', 'Casa di nonna Ada', 'town_day', f, '#f6e6c4', 'town', ('paese', 330, 362, 'down'))
    for x in range(30, 460, 24):
        d.line([(x, 12), (x, 86)], fill=rgb('#f0dab0'), width=3)
    d.ellipse([150, 190, 330, 260], fill=rgb('#c8543a'))
    d.ellipse([158, 195, 322, 255], fill=rgb('#e88a5a'))
    box(d, [360, 26, 410, 66], '#8ad0ee', 2)
    d.line([(385, 28), (385, 64)], fill=(255, 255, 255), width=2)
    im.save(OUT + 'g_casa.png')
    put(a, indoor('cucina', 130, 48, f_kitchen), 90, 130)
    put(a, indoor('letto', 56, 80, f_bed), 420, 190)
    put(a, indoor('tavolo', 110, 46, f_table), 240, 236)
    put(a, indoor('foto', 34, 32, f_photo, (-17, -2, 34, 2)), 240, 62)


def spogliatoio():
    f = Image.new('RGB', (452, 200))
    d = ImageDraw.Draw(f)
    for y in range(0, 200, 20):
        for x in range(0, 452, 20):
            d.rectangle([x, y, x + 18, y + 18], fill=rgb('#c8d0dc') if (x + y) // 20 % 2 else rgb('#b4bece'))
    a, im, d = room('spogliatoio', 'Spogliatoio delle Comete', 'locker', f, '#8a98b4', 'hub', ('scuola', 960, 508, 'down'))
    im.save(OUT + 'g_spogliatoio.png')
    put(a, indoor('armadietti', 158, 66, f_lockers), 100, 118)
    put(a, indoor('armadietti', 158, 66, f_lockers), 380, 118)
    put(a, indoor('lavagna', 76, 44, f_board, (-38, -2, 76, 2)), 230, 70)
    put(a, bench(), 120, 220)
    put(a, bench(), 350, 220)
    put(a, ballcart(), 420, 270)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for f in (paese, scuola, porto, isola, casa, spogliatoio):
        f()
    prop('gatto', 28, 24, None, cat, False)
    prop('figurina', 16, 19, None, figurina, False)
    for a in A.values():        # ingombri degli oggetti
        for n, x, y in a['props']:
            q = PROPS[n]
            if q:
                a['solids'].append([round(x + q[0]), round(y + q[1]), round(q[2]), round(q[3])])
    for f in os.listdir(OUT):   # meno colori, file piu' piccoli
        if f.endswith('.png') and f.startswith('g_'):
            Image.open(OUT + f).convert('RGB').quantize(96, dither=Image.Dither.NONE).save(OUT + f)
    dump = lambda v: json.dumps(v, ensure_ascii=False, separators=(',', ':'))
    with open(R + '/data/map.json', 'w') as o:
        o.write('{\n' + ',\n'.join('"%s": {\n' % k + ',\n'.join(' "%s": %s' % (p, dump(v)) for p, v in a.items()) + '\n}' for k, a in A.items()) + '\n}\n')
    print({k: (len(a['props']), len(a['solids'])) for k, a in A.items()}, len(PROPS))
