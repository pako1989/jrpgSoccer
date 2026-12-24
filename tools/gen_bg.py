"""Sfondi delle scene (800x360), campo da gioco, pallone, rete, icona."""
import os, random, math
import numpy as np
from pix import *
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..') + '/assets/'
W, H = 800, 360
B4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def grad(w, h, stops, steps=14):
    """Sfumatura verticale con dithering ordinato."""
    y = np.linspace(0, 1, h)
    ps = [s[0] for s in stops]
    cs = np.array([rgb(s[1]) for s in stops], float)
    pal_ = np.stack([np.interp(np.linspace(0, 1, steps), ps, cs[:, i]) for i in range(3)], 1)
    v = y[:, None] * (steps - 1) + np.tile(B4, (h // 4 + 1, w // 4 + 1))[:h, :w] - .001
    return Image.fromarray(pal_[np.clip(v.astype(int), 0, steps - 1)].astype('uint8'), 'RGB')


def cloud(d, x, y, s, c, c2):
    r = random.Random(int(x * 7 + y))
    bl = [(x + (i - 3) * s * .55, y - r.random() * s * .5, s * (.35 + .35 * r.random()) * (1 - abs(i - 3) * .13)) for i in range(7)]
    for bx, by, br in bl:
        d.ellipse([bx - br, by - br + 3, bx + br, by + br + 3], fill=c2)
    for bx, by, br in bl:
        d.ellipse([bx - br, by - br, bx + br, by + br - 1], fill=c)


def tree(d, x, y, s, c, pine=False):
    d.rectangle([x - s * .07, y - s * .5, x + s * .07, y], fill=shade('#7a5232', .1))
    if pine:
        for i in range(4):
            w = s * (.42 - i * .08)
            d.polygon([(x - w, y - s * (.28 + i * .2)), (x + w, y - s * (.28 + i * .2)), (x, y - s * (.62 + i * .2))], fill=mix(shade(c, .3), light(c, .1), i / 3))
        return
    for ox, oy, r, k in [(-.22, -.62, .24, .3), (.24, -.6, .25, .35), (0, -.8, .3, .1), (-.1, -.88, .17, -.2), (.1, -.55, .2, .2)]:
        cc = shade(c, k) if k > 0 else light(c, -k)
        d.ellipse([x + ox * s - r * s, y + oy * s - r * s, x + ox * s + r * s, y + oy * s + r * s], fill=cc)


def house(d, x, y, w, h, wall, roof, lit=False):
    wall = rgb(wall)
    d.rectangle([x, y - h, x + w, y], fill=wall)
    d.rectangle([x + w * .72, y - h, x + w, y], fill=shade(wall, .18))
    d.polygon([(x - 5, y - h), (x + w + 5, y - h), (x + w - 5, y - h - 15), (x + 5, y - h - 15)], fill=roof)
    for i in range(int(w // 8)):
        d.line([(x + 4 + i * 8, y - h - 14), (x + i * 8, y - h - 1)], fill=shade(roof, .25))
    for wx in range(int(x + 7), int(x + w - 10), 17):
        for wy in range(int(y - h + 9), int(y - 14), 22):
            on = lit and (wx * 7 + wy * 3) % 5 < 3
            d.rectangle([wx, wy, wx + 8, wy + 11], fill=(255, 224, 130) if on else (92, 128, 160))
            d.rectangle([wx - 3, wy, wx - 1, wy + 11], fill=shade(roof, .1))
            d.rectangle([wx + 9, wy, wx + 11, wy + 11], fill=shade(roof, .1))
            d.line([(wx, wy + 5), (wx + 8, wy + 5)], fill=shade(wall, .1))


def goal(d, x, y, s, front=True):
    c = (245, 245, 250)
    for i in range(0, int(s * 2.4), 5):
        d.line([(x + i, y - s), (x + i + 6, y - 3)], fill=(200, 210, 215))
    for j in range(0, int(s), 5):
        d.line([(x, y - j), (x + s * 2.4, y - j)], fill=(200, 210, 215))
    d.rectangle([x, y - s, x + s * 2.4, y - s + 3], fill=c)
    d.rectangle([x, y - s, x + 3, y], fill=c)
    d.rectangle([x + s * 2.4 - 3, y - s, x + s * 2.4, y], fill=c)


def grass(im, d, y0, c1, c2, seed=1):
    g = grad(W, H - y0, [(0, shade(c1, .15)), (1, c1)], 8)
    im.paste(g, (0, y0))
    r = random.Random(seed)
    for _ in range(900):
        x, y = r.randrange(W), int(y0 + (H - y0) * r.random() ** .8)
        d.line([(x, y), (x + r.choice([-1, 0, 1]), y - 1 - (y - y0) // 40)], fill=r.choice([rgb(c2), shade(c1, .25), light(c1, .2)]))


def crowd(d, y0, y1, r, night=False, x0=0, x1=W):
    cols = ['#d8443a', '#f0c040', '#4a7ac0', '#e8e8f0', '#3a9a60', '#f07a20', '#8a5bd0']
    row = 0
    for y in range(y0, y1, 8):
        k = .55 - .3 * (y - y0) / max(1, y1 - y0) if night else .2
        d.rectangle([x0, y, x1, y + 8], fill=shade('#5a6070', k))
        for x in range(x0 + row % 2 * 4, x1, 8):
            if r.random() < .9:
                sk = shade(r.choice(['#f8d2b0', '#eebb92', '#cf9468', '#8a5a3c']), k)
                d.rectangle([x + 1, y + 3, x + 6, y + 8], fill=shade(r.choice(cols), k))
                d.rectangle([x + 2, y, x + 5, y + 3], fill=sk)
                d.line([(x + 2, y - 1), (x + 5, y - 1)], fill=shade(r.choice(['#23232f', '#6b4226', '#c98a3a']), k))
        row += 1


def town(sun):
    st = {'day': [(0, '#3f8fe0'), (.6, '#9fdcf5'), (1, '#e6f8f0')], 'sunset': [(0, '#4a3a8a'), (.35, '#c0508a'), (.65, '#f58a4a'), (1, '#ffe08a')], 'night': [(0, '#0e1338'), (.6, '#28306a'), (1, '#5a5a9a')]}[sun]
    im = grad(W, H, st, 18)
    d = ImageDraw.Draw(im)
    r = random.Random(4)
    if sun == 'night':
        for _ in range(130):
            x, y = r.randrange(W), r.randrange(170)
            d.point((x, y), fill=(255, 255, 230))
        d.ellipse([600, 40, 650, 90], fill=(250, 245, 210))
        d.ellipse([612, 34, 658, 82], fill=rgb('#161c48'))
    elif sun == 'sunset':
        d.ellipse([350, 130, 430, 210], fill=(255, 244, 180))
    cc = {'day': ('#ffffff', '#cfe8f5'), 'sunset': ('#ffc0a0', '#d8708a'), 'night': ('#3a4480', '#2c356c')}[sun]
    for x, y, s in [(90, 70, 26), (300, 45, 18), (520, 95, 30), (720, 60, 22)]:
        cloud(d, x, y, s, rgb(cc[0]), rgb(cc[1]))
    # mare
    sea = {'day': ('#2f7ac0', '#7ad0e0'), 'sunset': ('#7a4a90', '#ffc070'), 'night': ('#1a2458', '#6a74b0')}[sun]
    im.paste(rgb(sea[0]), (0, 240, W, 300))
    im.paste(grad(W, 60, [(0, sea[0]), (1, light(sea[0], .2))], 8), (0, 190))
    for _ in range(170):
        x, y = r.randrange(W), 191 + r.randrange(58)
        if sun == 'sunset' and r.random() < .5:
            x = int(390 + r.gauss(0, 10 + (y - 190) * .8))
        d.line([(x, y), (x + 3 + (y - 190) // 6, y)], fill=rgb(sea[1]))
    k = {'day': 0, 'sunset': .28, 'night': .58}[sun]
    f = lambda c: shade(c, k)
    d.polygon([(560, 192), (640, 150), (700, 162), (800, 120), (800, 250), (540, 250)], fill=f('#5a9a6a'))
    d.rectangle([700, 104, 712, 150], fill=f('#f0f0f0'))
    d.rectangle([700, 118, 712, 128], fill=f('#d04030'))
    d.rectangle([698, 96, 714, 105], fill=(255, 240, 160) if sun != 'day' else f('#506070'))
    walls = ['#f5e6c8', '#f2c9a0', '#e8a088', '#f0dc90', '#dfe8ee', '#f0b8a8']
    x = -10
    i = 0
    while x < W:
        w = r.choice([50, 62, 74, 86])
        house(d, x, 296, w, r.choice([52, 66, 80, 94]), f(walls[i % 6]), f(r.choice(['#c8543a', '#b8482e', '#a84a3a'])), sun != 'day')
        x += w + r.choice([2, 4, 14])
        i += 1
    d.rectangle([0, 294, W, H], fill=f('#c8b89a'))
    for y in range(298, H, 10):
        for x in range((y // 10) % 2 * 10 - 10, W, 22):
            d.rectangle([x, y, x + 19, y + 7], fill=f(mix('#d8c8a8', '#b8a688', r.random())))
    d.rectangle([0, 290, W, 296], fill=f('#8a7a68'))
    for x in (120, 420, 690):
        tree(d, x, 306, 70, f('#4a9a4a'))
    return im


def pitchside(sun, gym=False):
    st = [(0, '#4aa0e8'), (1, '#d8f4f8')] if sun == 'day' else [(0, '#5a3a8a'), (.5, '#e0607a'), (1, '#ffd080')]
    im = grad(W, H, st, 16)
    d = ImageDraw.Draw(im)
    k = 0 if sun == 'day' else .28
    f = lambda c: shade(c, k)
    cc = ('#ffffff', '#cfe8f5') if sun == 'day' else ('#ffc8a0', '#e07a8a')
    for x, y, s in [(140, 60, 24), (430, 40, 20), (650, 80, 28)]:
        cloud(d, x, y, s, rgb(cc[0]), rgb(cc[1]))
    d.polygon([(0, 190), (120, 140), (260, 175), (420, 130), (600, 170), (720, 145), (800, 170), (800, 230), (0, 230)], fill=f('#6aa88a'))
    # scuola
    d.rectangle([250, 110, 560, 212], fill=f('#f0e2c4'))
    d.rectangle([380, 86, 430, 212], fill=f('#e4d2ae'))
    d.polygon([(372, 88), (438, 88), (405, 64)], fill=f('#c8543a'))
    d.ellipse([394, 92, 416, 114], fill=f('#ffffff'))
    d.line([(405, 103), (405, 96)], fill=INK)
    d.line([(405, 103), (410, 105)], fill=INK)
    d.rectangle([246, 104, 380, 112], fill=f('#c8543a'))
    d.rectangle([430, 104, 564, 112], fill=f('#c8543a'))
    for y in (122, 152, 182):
        for x in list(range(260, 370, 22)) + list(range(440, 550, 22)):
            d.rectangle([x, y, x + 14, y + 18], fill=f('#7ab0d0') if sun == 'day' else (255, 210, 120))
            d.line([(x + 7, y), (x + 7, y + 18)], fill=f('#ffffff'))
    d.rectangle([396, 180, 414, 212], fill=f('#7a5232'))
    for x in (30, 90, 160, 215, 600, 660, 730, 790):
        tree(d, x, 216, 78, f('#4a9a4a'))
    grass(im, d, 212, f('#5ab04a'), f('#3f8f3a'))
    for y, w in ((240, 2), (330, 4)):
        d.rectangle([0, y, W, y + w], fill=f('#f4f8f0'))
    d.line([(240, 240), (90, 334)], fill=f('#f4f8f0'), width=3)
    goal(d, 560, 262, 46)
    for x, y in ((180, 280), (215, 288), (250, 296)):
        d.polygon([(x - 6, y), (x + 6, y), (x, y - 15)], fill=f('#f07a20'))
        d.line([(x - 3, y - 6), (x + 3, y - 6)], fill=(255, 255, 255), width=2)
    return im


def locker():
    im = grad(W, H, [(0, '#8a94a8'), (1, '#b8c0cc')], 10)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, W, 40], fill=(110, 120, 140))
    for x in (130, 400, 670):
        d.rectangle([x - 60, 26, x + 60, 34], fill=(255, 255, 235))
        d.polygon([(x - 60, 35), (x + 60, 35), (x + 90, 48), (x - 90, 48)], fill=(205, 212, 218))
    for i, x in enumerate(range(8, W, 66)):
        c = rgb('#f07a20') if i % 2 == 0 else rgb('#1d2f6b')
        d.rectangle([x, 80, x + 60, 262], fill=INK)
        d.rectangle([x + 2, 82, x + 58, 260], fill=c)
        d.rectangle([x + 48, 82, x + 58, 260], fill=shade(c))
        for j in range(4):
            d.line([(x + 12, 96 + j * 6), (x + 42, 96 + j * 6)], fill=shade(c, .5), width=2)
        d.rectangle([x + 40, 168, x + 44, 182], fill=(230, 230, 235))
    d.rectangle([0, 262, W, H], fill=rgb('#7a6a5a'))
    for y in range(264, H, 16):
        for x in range((y // 16) % 2 * 16 - 16, W, 32):
            d.rectangle([x, y, x + 30, y + 14], fill=mix('#c8baa4', '#a89a86', ((x * 3 + y) % 7) / 7))
    d.rectangle([60, 276, 740, 290], fill=INK)
    d.rectangle([62, 278, 738, 286], fill=rgb('#d0985a'))
    for x in (90, 400, 700):
        d.rectangle([x, 290, x + 10, 322], fill=rgb('#6a7080'))
    d.ellipse([480, 252, 506, 278], fill=INK)
    d.ellipse([482, 254, 504, 276], fill=(245, 245, 245))
    d.polygon([(493, 260), (499, 264), (497, 271), (489, 271), (487, 264)], fill=INK)
    return im


def stadium(night):
    im = grad(W, H, [(0, '#0a0e2c'), (1, '#2c3a7a')] if night else [(0, '#3f8fe0'), (1, '#c8f0fa')], 14)
    d = ImageDraw.Draw(im)
    r = random.Random(9)
    if night:
        for _ in range(80):
            d.point((r.randrange(W), r.randrange(90)), fill=(255, 255, 240))
    else:
        cloud(d, 200, 40, 20, (255, 255, 255), rgb('#cfe8f5'))
        cloud(d, 560, 50, 24, (255, 255, 255), rgb('#cfe8f5'))
    d.polygon([(0, 84), (400, 106), (800, 84), (800, 230), (0, 230)], fill=(70, 76, 96))
    crowd(d, 110, 206, r, night)
    d.polygon([(0, 78), (400, 100), (800, 78), (800, 90), (400, 112), (0, 90)], fill=(205, 212, 226))
    for x in (60, 270, 530, 740):
        d.rectangle([x - 3, 26, x + 3, 100], fill=(150, 158, 175))
        d.rectangle([x - 26, 8, x + 26, 28], fill=(90, 98, 118))
        for i in range(6):
            for j in range(2):
                d.rectangle([x - 23 + i * 8, 10 + j * 9, x - 18 + i * 8, 15 + j * 9], fill=(255, 255, 215) if night else (225, 235, 240))
    k = .3 if night else 0
    d.rectangle([0, 206, W, 224], fill=shade('#e8ecf0', k))
    for i, x in enumerate(range(0, W, 100)):
        d.rectangle([x + 2, 208, x + 97, 222], fill=shade(['#d8443a', '#2f6fd0', '#f0c040', '#2f9e5b'][i % 4], k))
        d.rectangle([x + 20, 213, x + 78, 216], fill=(250, 250, 250))
    grass(im, d, 224, shade('#4fae48', k), shade('#3a8a38', k), 3)
    for i in range(0, 9, 2):
        x0, x1 = 400 + (i - 4.5) * 130, 400 + (i - 3.5) * 130
        q = Image.new('L', (W, H), 0)
        ImageDraw.Draw(q).polygon([(400 + (x0 - 400) * .6, 224), (400 + (x1 - 400) * .6, 224), (400 + (x1 - 400) * 1.3, 360), (400 + (x0 - 400) * 1.3, 360)], fill=26)
        im.paste((255, 255, 210), (0, 0), q)
    d.rectangle([0, 250, W, 252], fill=(240, 246, 238))
    d.arc([260, 250, 540, 350], 0, 360, fill=(240, 246, 238), width=3)
    return im


def island(sun):
    """L'Isola delle Stelle vista dalla spiaggia: stadio, palme, mare."""
    night = sun == 'night'
    im = grad(W, H, [(0, '#0c1034'), (.6, '#2a2a6a'), (1, '#6a5aa0')] if night else [(0, '#2f8fe0'), (.6, '#8fdcf0'), (1, '#e8faf0')], 18)
    d = ImageDraw.Draw(im)
    r = random.Random(12)
    k = .5 if night else 0
    f = lambda c: shade(c, k)
    if night:
        for _ in range(170):
            d.point((r.randrange(W), r.randrange(180)), fill=(255, 255, 230))
        for i in range(60):         # la cometa di Hoshi
            d.line([(560 + i * 2, 60 - i // 3), (563 + i * 2, 60 - i // 3 + max(0, 5 - i // 12))], fill=mix('#fff6c0', '#2a2a6a', i / 60))
        d.ellipse([552, 55, 564, 67], fill=(255, 255, 240))
    else:
        for x, y, s in [(110, 60, 24), (380, 40, 18), (690, 70, 28)]:
            cloud(d, x, y, s, (255, 255, 255), rgb('#cfe8f5'))
    im.paste(rgb(f('#2f8ac8')), (0, 196, W, 290))
    for _ in range(150):
        x, y = r.randrange(W), 198 + r.randrange(70)
        d.line([(x, y), (x + 4 + (y - 196) // 6, y)], fill=f('#8adcec'))
    d.polygon([(60, 214), (160, 170), (300, 186), (470, 160), (640, 188), (760, 214)], fill=f('#5aaa62'))
    # stadio
    d.ellipse([230, 104, 590, 226], fill=INK)
    d.ellipse([233, 107, 587, 223], fill=f('#e4e6f0'))
    d.ellipse([262, 112, 558, 160], fill=f('#5a6278'))
    d.ellipse([280, 120, 540, 156], fill=(120, 220, 130) if night else rgb('#58b04c'))
    for x in range(252, 570, 24):
        q = abs(x - 410) / 180.0
        d.pieslice([x, 164 - q * 10, x + 15, 190 - q * 14], 180, 360, fill=(255, 224, 130) if night else f('#4a5a9a'))
        d.rectangle([x, 176 - q * 12, x + 15, 208 - q * 26], fill=(255, 224, 130) if night else f('#4a5a9a'))
    for x in (270, 340, 480, 550):
        d.rectangle([x - 1, 74, x + 1, 122], fill=INK)
        d.rectangle([x - 13, 66, x + 13, 78], fill=(255, 255, 215) if night else f('#8a90a8'), outline=INK)
    # spiaggia
    d.polygon([(0, 262), (260, 250), (560, 256), (800, 244), (800, 360), (0, 360)], fill=f('#fff6e0'))
    d.polygon([(0, 268), (260, 256), (560, 262), (800, 250), (800, 360), (0, 360)], fill=f('#f0dca0'))
    for _ in range(500):
        x, y = r.randrange(W), 272 + r.randrange(88)
        d.point((x, y), fill=f(r.choice(['#d8c080', '#fff0c0'])))
    for bx, by, s in ((70, 330, 1), (190, 300, -1), (690, 318, -1), (760, 340, 1)):
        pts = [(bx + s * 26 * math.sin(i / 12 * 1.5), by - i * 14) for i in range(13)]
        d.line(pts, fill=INK, width=13)
        d.line(pts, fill=f('#a87a48'), width=9)
        tx, ty = pts[-1]
        for a in (190, 155, 222, 270, 318, 350, 25):
            q = [(tx + math.cos(math.radians(a)) * z, ty + math.sin(math.radians(a)) * z * .7 + (z / 30.0) ** 2 * 8) for z in range(0, 72, 6)]
            d.line(q, fill=INK, width=13)
            d.line(q, fill=f('#3f9a52'), width=9)
            d.line(q, fill=f('#7acc62'), width=2)
    return im


def pitch():
    """Campo 1600x960 con margine di 120 pixel e tribune."""
    M = 120
    w, h = 1600 + 2 * M, 960 + 2 * M
    im = Image.new('RGB', (w, h), rgb('#3f8f3f'))
    d = ImageDraw.Draw(im)
    for i in range(-1, 17):
        d.rectangle([M + i * 100, 0, M + i * 100 + 99, h], fill=rgb('#58b04c') if i % 2 else rgb('#4ea545'))
    a = np.array(im)
    rs = np.random.RandomState(3)
    n = rs.rand(h, w)
    a[n > .965] = (a[n > .965] * .88).astype('uint8')
    a[n < .02] = np.clip(a[n < .02] * 1.1, 0, 255).astype('uint8')
    im = Image.fromarray(a)
    d = ImageDraw.Draw(im)
    c, lw = (240, 248, 236), 4
    d.rectangle([M, M, M + 1600, M + 960], outline=c, width=lw)
    d.line([(M + 800, M), (M + 800, M + 960)], fill=c, width=lw)
    d.ellipse([M + 670, M + 350, M + 930, M + 610], outline=c, width=lw)
    d.ellipse([M + 793, M + 473, M + 807, M + 487], fill=c)
    for s in (0, 1):
        X = lambda v: M + (v if s == 0 else 1600 - v)
        bx = lambda x, y: d.rectangle([min(X(0), X(x)), M + 480 - y, max(X(0), X(x)), M + 480 + y], outline=c, width=lw)
        bx(90, 150)
        bx(250, 270)
        d.ellipse([X(175) - 6, M + 474, X(175) + 6, M + 486], fill=c)
        d.arc([X(175) - 125, M + 355, X(175) + 125, M + 605], *((-52, 52) if s == 0 else (128, 232)), fill=c, width=lw)
        # porta
        x0, x1 = sorted((X(0), X(-46)))
        for i in range(x0, x1, 6):
            d.line([(i, M + 396), (i, M + 564)], fill=(205, 220, 215))
        for j in range(M + 396, M + 565, 6):
            d.line([(x0, j), (x1, j)], fill=(205, 220, 215))
        d.rectangle([x0, M + 394, x1, M + 566], outline=(255, 255, 255), width=5)
    r = random.Random(5)
    crowd(d, 0, 76, r, x1=w)
    d.rectangle([0, 76, w, 82], fill=(210, 216, 226))
    for i, x in enumerate(range(0, w, 115)):
        d.rectangle([x, 82, x + 114, 102], fill=rgb(['#d8443a', '#2f6fd0', '#f0c040', '#2f9e5b'][i % 4]))
        d.rectangle([x + 20, 89, x + 94, 94], fill=(250, 250, 250))
    d.rectangle([0, 102, w, 105], fill=(40, 90, 44))
    for x in range(0, w, 8):
        d.rectangle([x, h - 44, x + 7, h], fill=rgb('#8a8f9c') if x % 16 else rgb('#7a8090'))
    d.rectangle([0, h - 48, w, h - 44], fill=(230, 234, 240))
    im.quantize(64, dither=Image.Dither.NONE).save(R + 'bg/pitch.png')


def ball(sz, n=4):
    s = Image.new('RGBA', (sz * n, sz))
    for i in range(n):
        c = Canvas(sz, sz)
        r = sz / 2 - 1.2
        m = c.ell(sz / 2, sz / 2, r, r, (250, 250, 250), 1, sh=(178, 186, 214), off=(sz * .09, sz * .09))
        for a in range(5):
            t = math.radians(a * 72 + i * 72 / n)
            c.shape([(sz / 2 + r * .95 * math.cos(t) + r * .33 * math.cos(b), sz / 2 + r * .95 * math.sin(t) + r * .33 * math.sin(b)) for b in [t + math.radians(72 * q) for q in range(5)]], INK, 0, sh=False, clip=m)
        c.shape([(sz / 2 + r * .36 * math.cos(math.radians(b * 72 + 36 + i * 72 / n)), sz / 2 + r * .36 * math.sin(math.radians(b * 72 + 36 + i * 72 / n))) for b in range(5)], INK, 0, sh=False, clip=m)
        s.paste(c.out(12), (i * sz, 0))
    return s


if __name__ == '__main__':
    for n in ('day', 'sunset', 'night'):
        town(n).save(R + f'bg/town_{n}.png')
    for n in ('day', 'night'):
        island(n).save(R + f'bg/island_{n}.png')
    pitchside('day').save(R + 'bg/school_day.png')
    pitchside('sunset').save(R + 'bg/school_sunset.png')
    locker().save(R + 'bg/locker.png')
    stadium(False).save(R + 'bg/stadium_day.png')
    stadium(True).save(R + 'bg/stadium_night.png')
    pitch()
    ball(12).save(R + 'ui/ball12.png')
    ball(40).save(R + 'ui/ball40.png')
    # rete della porta vista di lato, per la scena del tiro
    g = Image.new('RGBA', (150, 230))
    d = ImageDraw.Draw(g)
    for i in range(0, 150, 10):
        d.line([(i, 20 + i // 4), (i, 228)], fill=(225, 235, 240, 170), width=1)
    for j in range(0, 230, 10):
        d.line([(0, 20 + j), (150, 56 + j)], fill=(225, 235, 240, 170), width=1)
    d.rectangle([0, 16, 9, 229], fill=INK)
    d.rectangle([2, 18, 7, 229], fill=(250, 250, 255))
    d.line([(8, 18), (149, 56)], fill=(250, 250, 255), width=5)
    g.save(R + 'ui/goal.png')
    # icona: il pallone cometa
    c = Canvas(96, 96)
    c.shape([(0, 0), (96, 0), (96, 96), (0, 96)], '#1d2f6b', 0, sh=False)
    for w, col in ((30, '#d8443a'), (22, '#f07a20'), (13, '#ffe08a')):
        c.shape([(62 - w * .7, 34 - w * .7 + 10), (62 + w * .7 - 6, 34 + w * .7), (4, 92)], col, 0, sh=False)
    im = c.out(12)
    b = ball(40).crop((0, 0, 40, 40)).resize((54, 54), 0)
    im.paste(b, (38, 6), b)
    im.resize((432, 432), 0).save(R + 'ui/icon_fg.png')
    im.resize((192, 192), 0).save(R + 'ui/icon.png')
