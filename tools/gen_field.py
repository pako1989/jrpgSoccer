"""Sprite piccoli per il campo: 40x44, righe = lato, fronte, retro; colonne = fermo, 4 passi, calcio, scivolata, a terra."""
import json, os, sys
from pix import *
from head import head, head_back, SKIN
from gen_action import dirv, add
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
D = json.load(open(R + '/data/teams.json'))
W, H = 40, 44
COL = ['idle', 'r0', 'r1', 'r2', 'r3', 'kick', 'slide', 'down']


def sprite(p, team, view, fr):
    c = Canvas(W, H)
    look, gk = p['look'], p['role'] == 'GK'
    sk = rgb(SKIN[look[0]])
    ss = mix(sk, (170, 60, 70), .34)
    shirt = rgb(team['gk'] if gk else team['shirt'])
    trim, shorts, socks = rgb(team['trim']), rgb(team['shorts']), rgb(team['socks'])
    if gk:
        shorts, socks = shade(shirt, .45), shirt
    boot = (240, 240, 245) if sum(socks) < 330 else (45, 42, 60)
    L = .75
    side = view == 0
    bob = {'r0': -1, 'r2': -1}.get(fr, 0)
    rot = {'slide': -55, 'down': -80}.get(fr, 0)
    c.push(20 + (7 if rot else 0), 31 + bob + (6 if rot else 0), rot)
    sw = {'idle': 0, 'r0': 1, 'r1': .15, 'r2': -1, 'r3': -.15, 'kick': 0, 'slide': 0, 'down': .4}[fr]

    def leg(s, back):
        k = .2 if back else 0
        if side:
            a = s * 48
            b = a - (40 if s < 0 else 8 if s == 0 else 25) * (1 if fr[0] == 'r' else .3)
            if fr[0] == 'r' and abs(s) < .5:
                b = -70 if s < 0 else 0
                a = 20 if s < 0 else 0
            if fr == 'kick':
                a, b = (88, 84) if not back else (-12, -12)
            if fr == 'slide':
                a, b = (38, 34) if not back else (70, -30)
            h = (0, 0)
        else:
            h = (-2.6 if back else 2.6, 0)
            a = b = 0
        kn = add(h, dirv(a, 4.2))
        an = add(kn, dirv(b, 4.2))
        if not side:
            lift = max(0, s if view == 1 else -s) * 3
            an = (h[0], 8.4 - lift)
            kn = (h[0], 4.2 - lift * .3)
            if fr == 'kick' and not back:
                an = (h[0] + 1, 6)
        c.shape(limb(kn, an, 1.9, 1.7), shade(socks, k), L, off=(.8, .5))
        c.shape(limb(an, add(an, (2.2 if side else 0, .6)), 1.8, 1.6), shade(boot, k), L, sh=False)
        c.shape(limb(h, kn, 2.6, 2.7), shade(shorts, k), L, off=(.8, .5))

    def arm(s, back):
        k = .2 if back else 0
        if side:
            sh = (-.5 if back else .5, -8)
            e = add(sh, dirv(s * 50, 3.6))
            hnd = add(e, dirv(s * 50 + 50, 3.4))
        else:
            q = -1 if back else 1
            sh = (q * 4.4, -8)
            e = add(sh, (q * 1.8, 3))
            hnd = add(e, (q * .2 - q * max(0, s) * 1.5, 3 - max(0, s) * 3))
        c.shape(limb(e, hnd, 1.6, 1.5), (245, 245, 235) if gk else shade(sk, k * .6), L, sh=False)
        c.shape(limb(sh, e, 2.1, 2.1), shade(shirt, k), L, off=(.6, .6))
    arm(sw, True)
    leg(-sw, True)
    leg(sw, False)
    w = 4 if side else 5
    c.shape(curve([(-w, -9), (0, -11), (w, -9), (w - .4, 1, 1), (-w + .4, 1, 1)]), shirt, L, off=(1.6, .8))
    c.line([(-w + 1, -.4), (w - 1, -.4)], shorts, 1.6)
    if view == 2:
        c.line([(0, -7), (0, -3)], trim, 1.6)
    else:
        c.line([(-2, -10), (1 if side else 0, -8), (3, -10)], trim, 1.2)
    arm(-sw, False)
    c.push(1 if side else 0, -18, -rot * .3, .30)
    if view == 2:
        head_back(c, look, L)
    else:
        head(c, look, 'normal', .9 if side else 0, L, mini=True)
        x = 2.6 * 3.3 if side else 0
        for ex, wd in (((-11 + x, 5), (11 + x * .7, 4)) if side else ((-11, 5), (11, 5))):
            c.shape([(ex - wd, -3), (ex + wd, -3), (ex + wd, 11), (ex - wd, 11)], INK, 0, sh=False)
            c.shape([(ex - wd, 5), (ex + wd * .2, 5), (ex + wd * .2, 11), (ex - wd, 11)], light(rgb(look[3]), .3), 0, sh=False)
    c.pop()
    c.pop()
    return c.out(28)


def job(a):
    p, t = a
    s = Image.new('RGBA', (W * len(COL), H * 3))
    for v in range(3):
        for i, f in enumerate(COL):
            s.paste(sprite(p, t, v, f), (W * i, H * v))
    s.save(f"{R}/assets/field/{p['id']}.png")


def civile(p):
    """Vestiti di tutti i giorni per gli abitanti della mappa."""
    c = p['coat']
    return p | {'role': ''}, dict(shirt=c, trim='#f4f0e8', shorts=shade(c, .55), socks=shade(c, .55), gk=c)


if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor
    jobs = [(p, t) for k, t in D.items() if k[0] != '_' for p in t['players'] + t.get('bench', [])] + [civile(p) for p in D['_npc']['players']]
    if len(sys.argv) > 1:
        jobs = [j for j in jobs if j[0]['id'] in sys.argv[1:]]
    with ProcessPoolExecutor(4) as ex:
        list(ex.map(job, jobs))
    if len(sys.argv) > 1:
        jobs = [j for j in jobs if j[0]['id'] in sys.argv[1:]]
    with ProcessPoolExecutor(4) as ex:
        list(ex.map(job, jobs))
