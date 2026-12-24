"""Testa anime parametrica, usata sia nei ritratti sia nelle scene d'azione.
Coordinate: centro del viso (0,0), viso largo circa 52 e alto 60 unita'. t = rotazione 0..1 verso destra."""
from pix import *

SKIN = ['#f8d2b0', '#eebb92', '#cf9468', '#8a5a3c']


def pal(look):
    return rgb(SKIN[look[0]]), rgb(look[2]), rgb(look[3]), look[1], look[4]


def spikes(cx, cy, specs, n0=None):
    """Ciocche: (angolo, raggio base, lunghezza, larghezza angolare)."""
    polys = []
    for ang, r, ln, w in specs:
        a = math.radians(ang)
        l, rr = math.radians(ang - w), math.radians(ang + w)
        polys.append([(cx + r * math.cos(l), cy + r * math.sin(l)), (cx + ln * math.cos(a), cy + ln * math.sin(a)),
                      (cx + r * math.cos(rr), cy + r * math.sin(rr)), (cx, cy)])
    return polys


def cap(cx=0, cy=-8, rx=30, ry=30, a0=180, a1=360, n=16):
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def back_hair(c, look, L):
    _, h, _, st, _ = pal(look)
    d = shade(h, .22)
    P = lambda p, **k: c.shape(p, d, L, sh=shade(h, .5), off=(3, 3), **k)
    if st == 'long':
        P(curve([(-31, -14), (-20, -36), (8, -38), (29, -18), (33, 14), (36, 44, 1), (22, 36), (0, 40), (-22, 36), (-37, 46, 1), (-33, 14)]))
    elif st == 'ponytail':
        P(curve([(-14, -30), (-38, -32), (-50, -10), (-46, 18), (-54, 40, 1), (-34, 24), (-30, -4)]))
        P(cap(0, -6, 31, 32, 90, 450))
    elif st == 'braid':
        for i, (x, y) in enumerate([(-30, 14), (-34, 25), (-36, 36), (-35, 46)]):
            P(curve([(x - 8, y - 5), (x, y - 8), (x + 8, y - 5), (x + 6, y + 6), (x, y + 9), (x - 6, y + 6)]))
        P(cap(0, -6, 31, 33, 90, 450))
    elif st == 'wavy':
        P(curve([(-30, -20), (0, -40), (30, -20), (34, 2), (30, 14), (37, 26, 1), (22, 26), (-22, 26), (-38, 28, 1), (-30, 12), (-35, 0)]))
    elif st in ('bob', 'bowl'):
        P(curve([(-31, -16), (0, -40), (31, -16), (34, 14), (28, 27), (-28, 27), (-34, 14)]))
    elif st == 'curly':
        P([cap(x, y, 14, 14, 0, 360) for x, y in [(-27, -8), (-27, -24), (-14, -36), (2, -40), (17, -35), (28, -22), (29, -6)]])
    elif st == 'wild':
        P(spikes(0, -6, [(a, 26, 48, 13) for a in range(150, 400, 25)]) + [cap(0, -6, 31, 31, 0, 360)])
    elif st == 'rival':
        P(curve([(-29, -20), (0, -40), (30, -20), (33, 6), (40, 30, 1), (26, 22), (20, 34, 1), (-20, 34, 1), (-26, 22), (-41, 30, 1), (-33, 6)]))
    elif st in ('spiky', 'twinA', 'twinB', 'swept'):
        P(spikes(0, -4, [(165, 25, 40, 14), (190, 25, 44, 14), (15, 25, 40, 14), (-10, 25, 42, 14)]))
    elif st == 'bun':
        P(cap(0, -42, 13, 11, 0, 360))
        P(cap(0, -6, 30, 32, 90, 450))


def front_hair(c, look, L, t):
    _, h, _, st, ex = pal(look)
    s = shade(h, .34)
    hi = light(h, .42)
    x = t * 7
    P = lambda p, **k: c.shape(p, h, L, sh=s, off=(2.4, 2.4), **k)
    top = [(-29, 2, 1), (-31, -14), (-22, -33), (0, -40), (22, -33), (31, -14), (29, 2, 1)]

    def fringe(zig):
        return curve(top) [:-8] + [(a + x if abs(a) < 26 else a, b) for a, b in zig]
    m = None
    if st == 'spiky':
        m = P([fringe([(24, -12), (19, 0), (13, -14), (5, -1), (-1, -15), (-10, 1), (-14, -14), (-23, 0), (-24, -10)])]
              + spikes(0, -14, [(-160, 24, 40, 14), (-135, 24, 46, 14), (-110, 24, 47, 13), (-85, 24, 50, 13), (-60, 24, 47, 13), (-35, 24, 45, 14), (-14, 24, 40, 14)]))
    elif st in ('twinA', 'twinB'):
        k = 1 if st == 'twinA' else -1
        m = P([fringe([(24, -10), (18, -2), (8, -18), (0, -4), (-8, -18), (-18, -2), (-24, -10)])]
              + spikes(0, -16, [(-90 + k * a, 22, l, 12) for a, l in [(-50, 40), (-20, 46), (10, 52), (40, 50), (68, 42)]]))
    elif st == 'wavy':
        m = P(curve(top[:-1] + [(30, 6, 1), (25 + x * .3, -10), (14 + x, -17), (2 + x, -20), (-6 + x, -12), (-16 + x, -7), (-26, 6, 1)]))
        P(curve([(-2 + x, -36), (12 + x, -46), (22, -38), (10 + x, -34)]))
    elif st == 'bob':
        m = P(curve(top[:-1] + [(32, 18, 1), (25, 12), (23 + x * .4, -6), (10 + x, -11), (-6 + x, -14, 1), (-14 + x, -7), (-24, -5), (-25, 12), (-32, 18, 1)]))
    elif st == 'bowl':
        m = P(curve(top[:-1] + [(32, 12, 1), (25, 6), (24, -7), (12 + x, -8), (0 + x, -7), (-12 + x, -8), (-24, -7), (-25, 6), (-32, 12, 1)]))
    elif st == 'buzz':
        m = P(curve([(-28, -4, 1), (-29, -18), (-18, -34), (0, -38), (18, -34), (29, -18), (28, -4, 1), (24, -16), (12 + x, -21), (-12 + x, -21), (-24, -16)]))
    elif st == 'short':
        m = P([fringe([(25, -10), (20, -16), (12, -11), (4, -18), (-4, -12), (-12, -18), (-19, -12), (-25, -12)])])
    elif st == 'mohawk':
        P(curve([(-27, -4, 1), (-28, -18), (-10, -33), (10, -33), (28, -18), (27, -4, 1), (22, -20), (0, -26), (-22, -20)]))
        m = P(curve([(-9 + x * .5, -20), (-13, -40), (-17, -54, 1), (-4, -47), (4, -58, 1), (8, -46), (19, -52, 1), (12, -36), (9 + x * .5, -18), (0 + x, -10, 1)]))
    elif st == 'curly':
        m = P([cap(px, py, 10, 10, 0, 360) for px, py in [(-24, -13), (-19, -25), (-8, -32), (5, -33), (17, -27), (25, -14)]] +
              [cap(px + x * .6, py, 7, 7, 0, 360) for px, py in [(-14, -16), (-3, -18), (9, -17), (18, -14)]])
    elif st in ('swept', 'ponytail', 'braid'):
        if st == 'swept':
            P(spikes(4, -20, [(-150, 16, 38, 16), (-115, 16, 36, 14), (-75, 16, 36, 14), (-40, 16, 38, 16)]))
        m = P(curve(top[:-1] + [(29, 10, 1), (24, -4), (15 + x, -14), (0 + x, -22, 1), (-9 + x, -8), (-20 + x * .5, -2), (-24, 0), (-29, 12, 1)]))
    elif st == 'long':
        m = P(curve(top[:-1] + [(33, 24, 1), (26, 12), (22 + x * .5, -12), (3 + x, -30, 1), (-16 + x * .5, -12), (-26, 12), (-33, 24, 1)]))
    elif st == 'wild':
        m = P([fringe([(26, -4), (20, -4), (15, -16), (8, -2), (0, -18), (-8, -2), (-15, -16), (-20, -4), (-26, -4)])]
              + spikes(0, -14, [(a, 24, 46, 12) for a in range(-155, -20, 22)]))
    elif st == 'rival':
        m = P([fringe([(25, 6), (20, 4), (15, -14), (9, 9), (3, -16), (-9, -1), (-14, -16), (-21, 6), (-26, 0)])]
              + spikes(0, -14, [(-150, 24, 41, 13), (-120, 24, 42, 13), (-60, 24, 42, 13), (-30, 24, 41, 13)]))
    elif st == 'bun':
        m = P(curve(top[:-1] + [(27, 0, 1), (17 + x, -17), (0 + x, -25, 1), (-17 + x, -17), (-27, 0, 1)]))
    elif st == 'bald':
        P(curve([(-28, 8, 1), (-32, -4), (-28, -14, 1), (-25, -4)]))
        P(curve([(28, 8, 1), (32, -4), (28, -14, 1), (25, -4)]))
    elif st == 'coach':
        cp = rgb('#c8382c')
        P(curve([(-28, 8, 1), (-31, -8), (-24, -12), (-23, 0)]))
        P(curve([(28, 8, 1), (31, -8), (24, -12), (23, 0)]))
        c.shape(curve([(-30, -12, 1), (-28, -30), (0, -43), (28, -30), (30, -12, 1), (0, -18)]), cp, L, off=(3, 3))
        c.shape(curve([(-20 + x, -16, 1), (6 + x, -22), (34 + x, -13, 1), (30 + x, -7), (6 + x, -13), (-16 + x, -9)]), shade(cp, .2), L)
    if m is not None and st not in ('buzz',):    # riflesso lucido
        c.shape(curve([(-20 + x * .5, -22), (-8 + x * .5, -30), (6 + x * .5, -31), (6 + x * .5, -28), (-6 + x * .5, -26), (-17 + x * .5, -17)]), hi, 0, sh=False, clip=m)
    if ex == 'band':
        b = rgb('#e8443a')
        c.shape(curve([(-30, -9, 1), (-14 + x, -14), (12 + x, -14), (30, -9, 1), (30, -16, 1), (12 + x, -21), (-14 + x, -21), (-30, -16, 1)]), b, L * .8, off=(1, 1.6))


def head_back(c, look, L):
    """Testa vista da dietro."""
    sk, h, ec, st, ex = pal(look)
    c.shape(curve([(-26, -14), (-24, 10), (-8, 28), (8, 28), (24, 10), (26, -14), (0, -34)]), sk, L)
    if st in ('bald', 'coach'):
        return
    front_hair(c, look, L, 0)
    low = 14 if st in ('buzz', 'short', 'mohawk') else 24
    c.shape(curve([(-29, -12), (-28, 8), (-15, low), (0, low + 3), (15, low), (28, 8), (29, -12), (0, -30)]), h, 0, sh=shade(h, .34), off=(5, 4))
    if ex == 'band':
        c.shape([(-29, -14), (29, -14), (29, -7), (-29, -7)], rgb('#e8443a'), 0)
    if st in ('ponytail', 'braid', 'long', 'rival'):
        c.shape(curve([(-9, -14), (9, -14), (12, 20), (0, 44, 1), (-12, 20)]), light(h, .08), L, off=(3, 3))


def eye(c, x, y, w, col, expr, L, side):
    """Occhio anni '90: alto, palpebra spessa, iride grande con riflesso."""
    if expr == 'happy':
        c.line(curve([(x - w, y + 3), (x, y - 4), (x + w, y + 3)], False), INK, 2.6)
        return
    if expr == 'closed' or expr == 'pain':
        k = 1 if expr == 'closed' else -1
        c.line(curve([(x - w, y - 1 * k), (x, y + 3 * k), (x + w, y - 1 * k)], False), INK, 2.4)
        return
    h = {'determined': 7.2, 'shock': 10, 'sad': 7.5}.get(expr, 8.6)
    top = -h
    inn = 3.5 if expr == 'determined' else 0
    sad = 3 if expr == 'sad' else 0
    # lato interno verso il naso
    s = side
    pts = [(x - s * w, y + top + 2 + inn, 1), (x, y + top - .5 + inn * .4), (x + s * w, y + top + 2.5 + sad, 1), (x + s * w * .85, y + h * .6), (x, y + h * .85), (x - s * w * .8, y + h * .55)]
    m = c.shape(curve(pts), (255, 255, 255), 0, sh=False)
    ir = w * (.45 if expr == 'shock' else .68)
    c.ell(x + 1 * .6, y + .3, ir, h * (.6 if expr == 'shock' else .95), shade(col, .45), 0, clip=m)
    c.ell(x + 1 * .6, y + 2.4, ir * .8, h * .55, light(col, .15), 0, clip=m)
    c.ell(x + 1 * .6, y + .2, ir * .42, h * .45, INK, 0, clip=m)
    c.ell(x - 1.6, y - h * .38, ir * .42, h * .3, (255, 255, 255), 0, clip=m)
    c.line([p[:2] for p in curve(pts[:3], False)], INK, 2.6)
    c.line([(x + s * w, y + top + 2.5 + sad), (x + s * w * .95, y + h * .1)], INK, 1.5)
    c.line([(x - s * w * .5, y + h * .85), (x + s * w * .6, y + h * .75)], shade(col, .6), 1)


def head(c, look, expr='normal', t=0.35, L=1.0, mini=False):
    sk, h, ec, st, ex = pal(look)
    ss = mix(sk, (170, 60, 70), .34)
    back_hair(c, look, L)
    x = t * 9
    # orecchie
    for s in (-1, 1):
        if s == 1 and t > .8:
            continue
        c.shape(curve([(s * 25, -4), (s * 32, -6), (s * 32, 4), (s * 26, 10)]), sk, L, sh=ss, off=(1.5, 1.5))
    f = curve([(-26, -14), (-26, 4), (-20, 18), (-4 + x, 31), (7 + x, 31), (21, 17), (26, 2), (26, -16), (0, -34)])
    fm = c.shape(f, sk, L, sh=ss, off=(3, 2.5))
    # ombra della frangia
    if st not in ('buzz', 'bald', 'mohawk'):
        c.shape([(-30, -30), (30, -30), (30, -6), (12, -9), (0, -7), (-12, -9), (-30, -4)], ss, 0, sh=False, clip=fm)
    if mini:
        front_hair(c, look, L, t)
        return
    wl, wr = 7.6 + t * .8, 7.6 - t * 2.2
    xl, xr = -12.5 + x, 11.5 + x * .92
    eye(c, xl, 3, wl, ec, expr, L, -1)
    eye(c, xr, 3, wr, ec, expr, L, 1)
    # sopracciglia
    bw = 3.6 if ex == 'brows' else 2.2
    bc = shade(h, .45)
    y = -9.5
    inn, out = {'determined': (4.5, -2.5), 'sad': (-3.5, 2), 'shock': (-3, -2), 'pain': (3, 0), 'happy': (-1.5, 0)}.get(expr, (1, 0))
    c.line(curve([(xl - 8, y + out + 1), (xl - 1, y - 1.5 + (inn + out) / 2), (xl + 7, y + inn)], False), bc, bw)
    c.line(curve([(xr + 7 - t * 2, y + out + 1), (xr + 1, y - 1.5 + (inn + out) / 2), (xr - 6, y + inn)], False), bc, bw)
    # naso e bocca
    nx = 1.5 + x * 1.25
    c.line([(nx, 11), (nx + 2.2, 15), (nx - 1, 16)], shade(ss, .25), 1.5)
    mx, my = 0 + x * 1.1, 22
    lip = (120, 40, 50)
    if expr == 'happy':
        mm = c.shape(curve([(mx - 8, my - 2, 1), (mx, my - 1), (mx + 8, my - 2, 1), (mx + 4, my + 5), (mx - 4, my + 5)]), lip, .7, sh=False)
        c.shape([(mx - 7, my - 3), (mx + 7, my - 3), (mx + 6, my + .6), (mx - 6, my + .6)], (255, 255, 255), 0, sh=False, clip=mm)
    elif expr == 'shock':
        c.shape(curve([(mx - 4, my), (mx, my - 3), (mx + 4, my), (mx, my + 6)]), lip, .7, sh=False)
    elif expr == 'shout':
        mm = c.shape(curve([(mx - 8, my - 4, 1), (mx, my - 5), (mx + 8, my - 4, 1), (mx + 6, my + 6), (mx - 6, my + 6)]), lip, .7, sh=False)
        c.shape([(mx - 7, my - 6), (mx + 7, my - 6), (mx + 6, my - 2), (mx - 6, my - 2)], (255, 255, 255), 0, sh=False, clip=mm)
    elif expr == 'sad':
        c.line(curve([(mx - 5, my + 2), (mx, my), (mx + 5, my + 2)], False), lip, 1.7)
    elif expr == 'determined':
        c.line([(mx - 6, my + .5), (mx + 5, my - .5)], lip, 1.8)
    elif expr == 'pain':
        c.shape([(mx - 7, my - 2), (mx + 7, my - 2), (mx + 6, my + 3), (mx - 6, my + 3)], (255, 255, 255), .7, sh=False)
    else:
        c.line(curve([(mx - 6, my - .5), (mx, my + 1.6), (mx + 7, my - 2)], False), lip, 1.7)
    if expr in ('happy',) or ex == 'freckles':
        for px in (xl - 5, xl - 1, xr + 1, xr + 5):
            c.ell(px, 13.5, 1.2 if ex == 'freckles' else 2, 1, mix(sk, (220, 90, 80), .5))
    if ex == 'scar':
        c.line([(xl - 6, -8), (xl - 1, 15)], mix(sk, (160, 60, 60), .6), 1.8)
    front_hair(c, look, L, t)
    if ex == 'glasses':
        g = (50, 60, 90)
        for gx, gw in ((xl, wl + 2.5), (xr, wr + 2.5)):
            pts = [(gx - gw, -5), (gx + gw, -5), (gx + gw, 9), (gx + gw - 3, 12), (gx - gw + 3, 12), (gx - gw, 9), (gx - gw, -5)]
            c.line(pts, g, 1.7)
        c.line([(xl + wl + 2, 1), (xr - wr - 2, 1)], g, 1.7)
