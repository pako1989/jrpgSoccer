"""Sprite grandi per le scene d'azione: scheletro + pose interpolate. Una riga per giocatore."""
import json, os, sys
from pix import *
from head import head, SKIN
from concurrent.futures import ProcessPoolExecutor
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
D = json.load(open(R + '/data/teams.json'))
CW, CH = 176, 168
# angoli in gradi: 0 = verso il basso, positivo = in avanti (destra). Arti: (superiore, inferiore)
# x,y = bacino; tr = busto; hd = testa; aF/aB braccia; lF/lB gambe; fF/fB piede; e = espressione
BASE = dict(x=84, y=96, rot=0, tr=8, hd=0, aF=(20, 60), aB=(-30, 20), lF=(12, -8), lB=(-12, -16), fF=90, fB=90, e='determined')


def P(**k):
    d = dict(BASE)
    d.update(k)
    return d


POSES = {
    'run0': P(tr=16, y=94, aF=(-50, 40), aB=(55, 120), lF=(62, -18), lB=(-32, -72), fF=80, fB=10),
    'run1': P(tr=16, y=90, aF=(-10, 60), aB=(15, 90), lF=(20, 8), lB=(18, -88), fF=92, fB=0),
    'run2': P(tr=16, y=94, aF=(55, 120), aB=(-50, 40), lF=(-32, -72), lB=(62, -18), fF=10, fB=80),
    'run3': P(tr=16, y=90, aF=(15, 90), aB=(-10, 60), lF=(18, -88), lB=(20, 8), fF=0, fB=92),
    'kick0': P(tr=-4, y=94, x=78, aF=(70, 40), aB=(-70, -40), lF=(-52, -128), lB=(24, 2), fF=-40, e='shout'),
    'kick1': P(tr=-14, y=93, x=80, aF=(86, 70), aB=(-86, -60), lF=(-70, -150), lB=(16, 0), fF=-60, e='shout'),
    'kick2': P(tr=6, y=95, x=84, aF=(-30, -10), aB=(60, 80), lF=(38, 14), lB=(-6, -8), fF=60, e='shout'),
    'kick3': P(tr=-18, y=94, x=82, aF=(-80, -60), aB=(80, 60), lF=(104, 100), lB=(-10, -4), fF=150, e='shout'),
    'over0': P(rot=-70, x=92, y=84, tr=0, aF=(70, 50), aB=(-60, -40), lF=(20, -50), lB=(60, 20), fF=60, e='shout'),
    'over1': P(rot=-125, x=92, y=74, tr=-6, aF=(80, 60), aB=(-70, -60), lF=(88, 74), lB=(-6, -60), fF=140, e='shout'),
    'head0': P(y=88, tr=-24, hd=-18, aF=(70, 110), aB=(-60, -20), lF=(-10, -70), lB=(-34, -96), fF=0, fB=-20, e='shout'),
    'head1': P(y=88, tr=30, hd=18, aF=(-60, -20), aB=(-70, -40), lF=(-10, -40), lB=(-30, -60), fF=20, fB=0, e='shout'),
    'slide': P(rot=-52, x=76, y=136, tr=14, hd=22, aF=(70, 110), aB=(-30, -20), lF=(36, 32), lB=(66, -30), fF=112, fB=60, e='shout'),
    'stop': P(tr=-14, y=100, aF=(70, 60), aB=(-70, -50), lF=(50, 24), lB=(-36, -52), fF=110, fB=50),
    'block': P(tr=-8, y=88, aF=(60, 130), aB=(-60, 20), lF=(46, 8), lB=(-26, -44), fF=95, fB=40, e='pain'),
    'fall': P(rot=-62, x=88, y=120, tr=10, hd=8, aF=(80, 60), aB=(-80, -110), lF=(70, 40), lB=(30, -10), fF=100, e='pain'),
    'ready': P(tr=20, y=102, aF=(40, 80), aB=(10, 70), lF=(48, -10), lB=(-10, -50), fF=90, fB=50),
    'dive0': P(rot=50, x=76, y=94, tr=10, hd=-14, aF=(140, 160), aB=(120, 150), lF=(20, -40), lB=(-20, -40), fF=30, fB=10, e='shout'),
    'dive1': P(rot=84, x=70, y=80, tr=0, hd=-26, aF=(174, 178), aB=(162, 172), lF=(14, -26), lB=(-14, -20), fF=20, fB=10, e='shout'),
    'catch': P(tr=16, y=104, aF=(50, 100), aB=(44, 96), lF=(60, -30), lB=(-6, -70), fF=90, fB=10, e='determined'),
    'win': P(tr=-6, y=94, up=1, hd=-6, aF=(165, 175), aB=(-160, -172), lF=(30, -50), lB=(-14, -40), fF=60, fB=20, e='happy'),
    'aura': P(tr=0, y=98, aF=(28, 60), aB=(-34, -4), lF=(22, 4), lB=(-22, -10), fF=92, fB=92, e='determined'),
}
ORDER = list(POSES)


def dirv(a, l):
    r = math.radians(a)
    return (math.sin(r) * l, math.cos(r) * l)


def band(c, p, a, w, col):
    n = dirv(a + 90, w * .92)
    c.line([(p[0] - n[0], p[1] - n[1]), (p[0] + n[0], p[1] + n[1])], col, 2.2)


def add(p, v):
    return (p[0] + v[0], p[1] + v[1])


def figure(p, team, pose):
    c = Canvas(CW, CH)
    look = p['look']
    gk = p['role'] == 'GK'
    sk = rgb(SKIN[look[0]])
    ss = mix(sk, (170, 60, 70), .34)
    shirt = rgb(team['gk'] if gk else team['shirt'])
    trim, shorts, socks = rgb(team['trim']), rgb(team['shorts']), rgb(team['socks'])
    if gk:
        shorts = shade(shirt, .45)
        socks = shirt
    boot = (240, 240, 245) if sum(socks) < 330 else (45, 42, 60)
    big = 1.16 if (look[1] == 'buzz' or look[4] == 'brows') else 1.0
    c.push(pose['x'], pose['y'], pose['rot'])
    hip = (0, 0)
    chest = add(hip, dirv(180 - pose['tr'], 31))
    neck = add(hip, dirv(180 - pose['tr'], 40))
    L = 1.0

    def leg(a, foot, back):
        k = .22 if back else 0
        h = (hip[0] + (-3 if back else 3), hip[1] - 1)
        knee = add(h, dirv(a[0], 28))
        ank = add(knee, dirv(a[1], 27))
        toe = add(ank, dirv(foot, 11))
        s1, s2, s3 = mix(sk, ss, k * 3), shade(socks, k), shade(shorts, k)
        c.shape(limb(h, knee, 7.5 * big, 5.6 * big), s1, L, sh=ss, off=(2, 1))
        c.shape(limb(knee, ank, 5.4 * big, 4.2), s1, L, sh=ss, off=(2, 1))
        mid = add(knee, dirv(a[1], 8))
        c.shape(limb(mid, ank, 6.0 * big, 4.6), s2, L, off=(2, 1))
        band(c, add(knee, dirv(a[1], 8)), a[1], 5.8 * big, shade(trim, k))
        c.shape(limb(add(ank, dirv(foot, -2.5)), toe, 5, 3.8), shade(boot, k), L, off=(1, 1.6))
        c.shape(limb(h, add(h, dirv(a[0], 17)), 9.5 * big, 10 * big, 3), s3, L, off=(2.5, 1))
        return ank

    def arm(a, back):
        k = .22 if back else 0
        s = add(chest, (-5 if back else 4, 1))
        s = add(s, dirv(180 - pose['tr'], 3))
        el = add(s, dirv(a[0], 19))
        ha = add(el, dirv(a[1], 18))
        s1 = mix(sk, ss, k * 3)
        cs = shade(shirt, k)
        if gk:
            c.shape(limb(el, ha, 5, 4), cs, L, off=(1.5, 1))
            c.shape(limb(add(ha, dirv(a[1], 1)), add(ha, dirv(a[1], 6)), 5.6, 5.8), (245, 245, 235), L, off=(1.5, 1.5))
            c.shape(limb(s, el, 6.5 * big, 5.4), cs, L, off=(2, 1))
        else:
            c.shape(limb(s, el, 5 * big, 4.3 * big), s1, L, sh=ss, off=(1.5, 1))
            c.shape(limb(el, ha, 4.4 * big, 3.4), s1, L, sh=ss, off=(1.5, 1))
            c.shape(limb(ha, add(ha, dirv(a[1], 4)), 4, 3.6), s1, L, sh=ss, off=(1.2, 1))
            c.shape(limb(s, add(s, dirv(a[0], 11)), 6.8 * big, 7.2 * big, 3), cs, L, off=(2, 1))
            band(c, add(s, dirv(a[0], 13)), a[0], 7 * big, shade(trim, k))
    arm(pose['aB'], True)
    leg(pose['lB'], pose['fB'], True)
    # busto
    ca, sa = math.cos(math.radians(pose['tr'])), math.sin(math.radians(pose['tr']))
    T = lambda x, y: (x * ca - y * sa, x * sa + y * ca)
    w = 13 * big
    c.shape([T(-3, -38), T(6, -38), T(7, -46), T(-2, -46)], sk, L, sh=ss, off=(1, 2))
    c.shape(curve([T(-w + 2, -36), T(0, -40), T(w - 1, -36), T(w, -22), T(w - 3, 2, ) + (1,), T(-w + 3, 2) + (1,), T(-w, -20)]), shirt, L, off=(4, 2))
    c.shape([T(-6, -40), T(2, -33), T(9, -40), T(11, -38), T(2, -29), T(-8, -38)], trim, 0, sh=False)
    for s in (-1, 1):
        c.line([T(s * (w - 3), -34), T(s * (w - 2.5), 0)], trim, 1.6)
    c.shape([T(-w + 3, -1), T(w - 3, -1), T(w - 1, 9), T(-w + 1, 9)], shorts, L, off=(3, 1))
    if not gk:
        n = str(p['num'])
        for i, ch in enumerate(n):
            digit(c, T, ch, -5.5 * (len(n) - 1) / 2 * 1.3 + i * 7 + 1.5, -22, trim)
    leg(pose['lF'], pose['fF'], False)
    if pose.get('up'):
        arm(pose['aF'], False)
    hp = add(neck, dirv(180 - pose['tr'], 13))
    c.push(hp[0] + 2, hp[1], pose['tr'] * .35 + pose['hd'], .56)
    head(c, look, pose['e'], .8, 1.1)
    c.pop()
    if not pose.get('up'):
        arm(pose['aF'], False)
    c.pop()
    return c.out(32)


SEG = {'0': 'abcdef', '1': 'bc', '2': 'abged', '3': 'abgcd', '4': 'fgbc', '5': 'afgcd', '6': 'afgecd', '7': 'abc', '8': 'abcdefg', '9': 'abcdfg'}


def digit(c, T, ch, x, y, col):
    a, b, h = -2.3, 2.3, 4.5
    pts = {'a': ((a, -h), (b, -h)), 'b': ((b, -h), (b, 0)), 'c': ((b, 0), (b, h)), 'd': ((a, h), (b, h)), 'e': ((a, 0), (a, h)), 'f': ((a, -h), (a, 0)), 'g': ((a, 0), (b, 0))}
    for s in SEG[ch]:
        p, q = pts[s]
        c.line([T(x + p[0], y + p[1]), T(x + q[0], y + q[1])], col, 1.7)


COLS = 8


def job(a):
    p, t = a
    rows = (len(ORDER) + COLS - 1) // COLS
    sheet = Image.new('RGBA', (CW * COLS, CH * rows))
    for i, n in enumerate(ORDER):
        sheet.paste(figure(p, t, POSES[n]), (CW * (i % COLS), CH * (i // COLS)))
    sheet.save(f"{R}/assets/action/{p['id']}.png")


if __name__ == '__main__':
    json.dump({'cell': [CW, CH], 'cols': COLS, 'order': ORDER}, open(R + '/data/action_atlas.json', 'w'))
    jobs = [(p, t) for k, t in D.items() if k[0] != '_' for p in t['players'] + t.get('bench', []) if 'art' not in p]
    if len(sys.argv) > 1:
        jobs = [j for j in jobs if j[0]['id'] in sys.argv[1:]]
    with ProcessPoolExecutor(4) as ex:
        list(ex.map(job, jobs))
