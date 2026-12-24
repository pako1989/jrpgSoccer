import json, os, sys
from pix import *
from head import head, SKIN
from concurrent.futures import ProcessPoolExecutor
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
D = json.load(open(R + '/data/teams.json'))
EXP = ['normal', 'happy', 'determined', 'shout', 'shock', 'sad']


def portrait(p, team, expr):
    c = Canvas(112, 112)
    look = p['look']
    sk = rgb(SKIN[look[0]])
    ss = mix(sk, (170, 60, 70), .34)
    coat = p.get('coat')
    col = rgb(coat) if coat else rgb(team['gk'] if p['role'] == 'GK' else team['shirt'])
    trim = (235, 235, 240) if coat else rgb(team['trim'])
    L = 1.0
    c.push(56, 55, 0, 1.06)
    big = look[1] in ('buzz', 'coach') or look[4] == 'brows'
    w = 47 if big else 41
    # i capelli lunghi dietro stanno dietro le spalle
    c.shape(curve([(-w, 62, 1), (-w + 3, 46), (-w + 17, 39), (-10, 34), (10, 34), (w - 17, 39), (w - 3, 46), (w, 62, 1)]), col, L, off=(4, 3))
    c.shape(curve([(-9, 18, 1), (-10, 34), (2, 44), (13, 34), (12, 18, 1)]), sk, L, sh=ss, off=(3, 8))
    c.shape([(-14, 32), (1, 46), (17, 32), (21, 36), (1, 54), (-18, 36)], trim, L * .8, off=(1, 2))
    if coat:
        c.line([(1, 52), (1, 64)], shade(col, .5), 1.5)
    else:
        for s in (-1, 1):
            c.line([(s * (w - 14), 42), (s * (w - 8), 62)], trim, 3)
    c.pop()
    c.push(56, 55, 0, 1.06)
    head(c, look, expr, .35, L)
    c.pop()
    return c.out(36)


def job(a):
    p, t = a
    sheet = Image.new('RGBA', (112 * len(EXP), 112))
    for i, e in enumerate(EXP):
        sheet.paste(portrait(p, t, e), (112 * i, 0))
    sheet.save(f"{R}/assets/portraits/{p['id']}.png")


if __name__ == '__main__':
    jobs = [(p, t) for t in D.values() if isinstance(t, dict) for p in t['players'] + t.get('bench', []) if 'art' not in p]
    if len(sys.argv) > 1:
        jobs = [j for j in jobs if j[0]['id'] in sys.argv[1:]]
    with ProcessPoolExecutor(4) as ex:
        list(ex.map(job, jobs))
