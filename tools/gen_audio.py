"""Musica chiptune ed effetti sonori originali, sintetizzati da zero."""
import os, subprocess, sys
import numpy as np
from concurrent.futures import ThreadPoolExecutor
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'audio')
SR = 32000
rs = np.random.RandomState(1)
N = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def midi(n):
    k = N[n[0]]
    i = 1
    if n[1] in '#b':
        k += 1 if n[1] == '#' else -1
        i = 2
    return 12 * (int(n[i:]) + 1) + k


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def pulse(f, n, duty=.25, vib=0.0):
    t = np.arange(n) / SR
    ph = f * t
    if vib:
        ph = ph + vib * f / 5.5 / 6.28 * (1 - np.cos(6.28 * 5.5 * t)) * np.clip(t * 4 - .6, 0, 1)
    # armoniche limitate: suono retro' senza aliasing
    y = np.zeros(n)
    for h in range(1, 16):
        if h * f > SR * .42:
            break
        y += np.sin(np.pi * h * duty) / h * np.cos(2 * np.pi * h * ph)
    return y * 1.1


def tri(f, n):
    p = (f * np.arange(n) / SR) % 1
    return 4 * np.abs(p - .5) - 1


def env(n, a=.005, d=.12, s=.6, r=.04):
    t = np.arange(n) / SR
    e = np.minimum(t / a, 1) * (s + (1 - s) * np.exp(-t / d))
    k = min(n, int(r * SR))
    e[-k:] *= np.linspace(1, 0, k)
    return e


def add(buf, at, y):
    i = int(at * SR)
    k = min(len(y), len(buf) - i)
    if k > 0:
        buf[i:i + k] += y[:k]


CH = {'': (0, 4, 7), 'm': (0, 3, 7), '7': (0, 4, 10), 'M7': (0, 4, 11), 'm7': (0, 3, 10), 's': (0, 5, 7)}


def chord(c):
    r = c[0] + (c[1] if len(c) > 1 and c[1] in '#b' else '')
    return midi(r + '3'), CH[c[len(r):]]


def drum(kind):
    if kind == 'k':
        n = int(.16 * SR)
        t = np.arange(n) / SR
        return np.sin(2 * np.pi * (50 * t + 9 * (1 - np.exp(-t * 28)))) * np.exp(-t * 20) * .85
    n = int((.16 if kind == 's' else .05) * SR)
    t = np.arange(n) / SR
    y = rs.randn(n)
    if kind == 's':
        return (y * .3 * np.exp(-t * 24) + np.sin(2 * np.pi * 185 * t) * .3 * np.exp(-t * 30))
    y = np.diff(y, prepend=0)
    return y * .1 * np.exp(-t * 80)


def song(name, bpm, chords, mel, dr, lead=.25, arp=True, mel2=None, bass='8', vol=1.0):
    """chords: accordi da 4 quarti. mel: 'nota:ottavi' separati da spazi, '-' = pausa. dr: 16 passi per battuta."""
    b = 60 / bpm
    total = len(chords) * 4 * b
    buf = np.zeros(int(total * SR) + SR)
    for i, c in enumerate(chords):
        r, iv = chord(c)
        t0 = i * 4 * b
        pat = {'8': [0, 0, 12, 0, 0, 12, 0, 12], '4': [0, None, 7, None, 0, None, 7, None], '1': [0] + [None] * 7, 'g': [0, 0, 0, 0, 0, 0, 7, 12]}[bass]
        for k, p in enumerate(pat):
            if p is None:
                continue
            d = b * (.46 if bass in '8g' else 3.8 if bass == '1' else .9)
            n = int(d * SR)
            add(buf, t0 + k * b / 2, tri(hz(r - 12 + p), n) * env(n, d=.3, s=.7) * .34)
        if arp:
            for k in range(16):
                m = r + 12 + iv[k % 3] + (12 if k % 6 >= 3 else 0)
                n = int(b * .24 * SR)
                add(buf, t0 + k * b / 4, pulse(hz(m), n, .125) * env(n, d=.05, s=.25) * .085)
        else:
            for v in iv:
                n = int(3.9 * b * SR)
                add(buf, t0, pulse(hz(r + 12 + v), n, .5) * env(n, a=.09, d=1.2, s=.5, r=.3) * .055)
        for k, ch in enumerate(dr):
            if ch == '.':
                continue
            for q in ({'K': 'kh', 'S': 'sh'}.get(ch, ch)):
                add(buf, t0 + k * b / 4, drum(q) * .8)
    for line, duty, v in ((mel, lead, .2), (mel2, .5, .1)):
        if not line:
            continue
        t = 0
        for tok in line.split():
            nn, _, ln = tok.partition(':')
            ln = float(ln or 1)
            if nn != '-':
                n = int(ln * b / 2 * .96 * SR)
                y = pulse(hz(midi(nn)), n, duty, .012 if ln >= 2 else 0) * env(n, d=.25, s=.6) * v
                add(buf, t * b / 2, y)
                add(buf, t * b / 2 + b * .75, y * .22)
            t += ln
        if abs(t - len(chords) * 8) > .01:
            print('ATTENZIONE', name, 'melodia', t, 'ottavi, attesi', len(chords) * 8)
    k = int(total * SR)
    buf[:len(buf) - k] += buf[k:]     # la coda rientra nell'inizio: loop senza stacco
    save(name, buf[:k] * vol, 5)


def save(name, y, q=4):
    y = np.tanh(y * 1.15) * .85
    w = (y * 32767).astype('<i2').tobytes()
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), f'{R}/{name}.ogg'], input=w, check=True)


def m_title():
    song('mus_title', 132, 'D Bm G A D Bm Em A G A F#m Bm G A D D'.split(),
         'D5:3 E5:1 F#5:2 A5:2 B5:3 A5:1 F#5:4 G5:3 F#5:1 E5:2 D5:2 E5:6 -:2 '
         'D5:3 E5:1 F#5:2 A5:2 D6:3 C#6:1 B5:4 G5:2 A5:2 B5:2 G5:2 A5:6 A5:1 A5:1 '
         'B5:3 B5:1 D6:2 B5:2 A5:3 C#6:1 E6:4 C#6:3 B5:1 A5:2 F#5:2 B5:6 A5:2 '
         'G5:2 A5:2 B5:2 D6:2 C#6:3 B5:1 A5:2 E5:2 D5:8 -:4 A4:2 A4:2', 'K.h.S.h.K.K.S.hh')


def m_hub():
    song('mus_hub', 112, 'F Dm Bb C F Dm Gm C Bb C Am Dm Gm C F C'.split(),
         'C5:1 F5:1 A5:2 G5:1 F5:1 C5:2 D5:1 F5:1 A5:2 F5:4 Bb5:2 A5:1 G5:1 F5:2 D5:2 E5:2 G5:2 C5:4 '
         'C5:1 F5:1 A5:2 C6:1 A5:1 F5:2 D5:1 F5:1 A5:2 D6:4 Bb5:2 A5:1 G5:1 A5:2 Bb5:2 G5:6 -:2 '
         'D6:3 C6:1 Bb5:2 A5:2 G5:3 A5:1 Bb5:2 G5:2 A5:3 G5:1 E5:2 C5:2 F5:4 A5:4 '
         'Bb5:2 A5:2 G5:2 F5:2 E5:2 F5:2 G5:2 Bb5:2 A5:3 G5:1 F5:4 -:8', 'k.h.s.h.k.k.s.h.', .5, bass='4')


def m_match():
    song('mus_match', 156, 'Em Em C D Em Em C B7 G D Em C G D C B7'.split(),
         'E5:2 B4:1 E5:1 G5:2 F#5:1 E5:1 F#5:2 G5:1 F#5:1 E5:2 B4:2 C5:2 E5:1 G5:1 C6:2 B5:1 G5:1 A5:3 G5:1 F#5:4 '
         'E5:2 B4:1 E5:1 G5:2 A5:1 B5:1 B5:3 A5:1 G5:2 E5:2 C6:2 B5:1 A5:1 G5:2 E5:2 F#5:2 D#5:2 B4:4 '
         'B5:3 D6:1 G5:4 A5:3 B5:1 F#5:4 G5:2 F#5:1 E5:1 B5:2 G5:2 E5:2 G5:2 C6:4 '
         'B5:3 D6:1 G5:2 B5:2 A5:2 F#5:1 A5:1 D6:4 C6:2 B5:2 A5:2 G5:2 F#5:4 -:1 B4:1 D#5:1 F#5:1', 'K.hhS.hhK.KhS.hh', bass='8')


def m_boss():
    song('mus_boss', 168, 'Am Am F G Am Am F E7 Dm Am Bb E7 Dm Am F E7'.split(),
         'A4:1 C5:1 E5:2 -:1 D5:1 C5:1 B4:1 A4:1 C5:1 E5:2 A5:4 F5:2 E5:1 D5:1 C5:2 A4:2 B4:2 D5:2 G5:3 F5:1 '
         'E5:1 C5:1 A4:2 -:1 D5:1 E5:1 G5:1 A5:3 G5:1 E5:4 F5:2 A5:2 C6:2 A5:2 G#5:4 E5:4 '
         'D6:3 C6:1 A5:2 F5:2 E5:2 A5:2 C6:4 D6:2 C6:1 Bb5:1 F5:4 G#5:2 B5:2 E6:4 '
         'D6:2 F6:2 D6:2 A5:2 C6:2 B5:1 A5:1 E5:4 F5:1 G5:1 A5:2 C6:2 A5:2 B5:2 G#5:2 E5:4', 'K.hhS.hKK.KhS.SS', .25, bass='g',
         mel2='A3:4 E4:4 A3:4 E4:4 F3:4 C4:4 G3:4 D4:4 A3:4 E4:4 A3:4 E4:4 F3:4 C4:4 E3:4 B3:4 '
              'D4:4 F4:4 A3:4 E4:4 Bb3:4 F4:4 E4:4 G#4:4 D4:4 F4:4 A3:4 E4:4 F4:4 C4:4 E4:8')


def m_story():
    song('mus_story', 84, 'C Am F G Em Am F G'.split(),
         'E5:3 D5:1 C5:2 G4:2 A4:4 C5:4 F5:2 E5:2 D5:2 C5:2 D5:6 -:2 '
         'G5:3 F#5:1 E5:2 B4:2 C5:4 E5:4 A5:2 G5:2 F5:2 C5:2 D5:4 B4:2 G4:2', '................', .5, arp=False, bass='4')


def m_town():
    song('mus_town', 104, 'G Em C D G Em Am D C D Bm Em Am D G G'.split(),
         'D5:2 B4:1 D5:1 G5:3 F#5:1 E5:2 G5:2 B4:4 E5:2 D5:1 C5:1 G4:2 C5:2 D5:3 E5:1 F#5:2 A5:2 '
         'B5:3 A5:1 G5:2 D5:2 E5:2 F#5:1 G5:1 B5:4 A5:2 G5:1 E5:1 C5:2 E5:2 D5:6 -:2 '
         'E5:2 G5:2 C6:3 B5:1 A5:2 F#5:2 D5:4 F#5:2 A5:2 B5:3 A5:1 G5:2 E5:2 B4:4 '
         'C5:2 E5:2 A5:2 G5:2 F#5:3 E5:1 D5:2 C5:2 B4:2 D5:2 G5:4 -:8', 'k...s.h.k.k.s...', .5, bass='4')


def m_island():
    song('mus_island', 118, 'A D E A F#m D E E A D C#m F#m Bm E A A'.split(),
         'E5:1 -:1 E5:1 C#5:1 E5:2 A5:2 F#5:1 -:1 F#5:1 D5:1 F#5:2 A5:2 G#5:2 F#5:1 E5:1 B4:2 E5:2 C#5:6 -:2 '
         'A5:1 -:1 A5:1 F#5:1 C#5:2 F#5:2 A5:2 F#5:2 D5:4 E5:1 F#5:1 G#5:1 A5:1 B5:4 G#5:2 B5:2 E5:4 '
         'C#6:3 B5:1 A5:2 E5:2 F#5:2 A5:2 D6:4 C#6:2 G#5:2 E5:2 G#5:2 A5:3 G#5:1 F#5:4 '
         'D5:2 F#5:2 B5:2 A5:2 G#5:3 F#5:1 E5:2 D5:2 C#5:2 E5:2 A5:4 -:8', 'k..kh.s.k.k.s.hh', .25, bass='8')


def m_sad():
    song('mus_sad', 70, 'Am F C G Dm Am Bb E7'.split(),
         'E5:4 C5:2 B4:2 A4:4 C5:4 G4:4 E5:3 D5:1 D5:8 F5:4 E5:2 D5:2 C5:4 E5:4 D5:4 F5:4 E5:6 -:2', '................', .5, arp=False, bass='1')


def m_win():
    song('mus_win', 140, 'C F G C Am F G C'.split(),
         'C5:1 E5:1 G5:2 C6:4 A5:2 C6:2 F5:4 B5:2 D6:2 G5:2 B5:2 C6:3 G5:1 E5:4 '
         'C6:2 B5:2 A5:2 E5:2 F5:2 A5:2 C6:4 D6:2 C6:2 B5:2 D6:2 C6:8', 'K.h.S.h.K.K.S.h.')


def sweep(f0, f1, d, duty=.25):
    n = int(d * SR)
    ph = np.cumsum(np.geomspace(f0, f1, n)) / SR
    return np.where(ph % 1 < duty, 1., -1.) * env(n, d=d, s=.4, r=d * .5) * .3


def noise(d, lo, k, a=.002):
    n = int(d * SR)
    t = np.arange(n) / SR
    y = rs.randn(n)
    w = max(1, int(SR / lo / 2))
    return np.convolve(y, np.ones(w) / np.sqrt(w), 'same') * np.exp(-t * k) * np.minimum(t / a, 1)


def seq(ns, d, duty=.25, v=.28, last=3):
    y = np.zeros(int((len(ns) * d + last * d + .1) * SR))
    for i, x in enumerate(ns):
        n = int(d * (last if i == len(ns) - 1 else 1) * SR)
        add(y, i * d, pulse(hz(midi(x)), n, duty) * env(n, d=.15, s=.5) * v)
    return y


def pad(*ps):
    y = np.zeros(int(max(a * SR + len(p) for a, p in ps)))
    for a, p in ps:
        add(y, a, p)
    return y


def sfx():
    t = np.arange(int(.62 * SR)) / SR
    wh = np.sin(2 * np.pi * 2350 * t + 5 * np.sin(2 * np.pi * 32 * t)) * np.minimum(t / .02, 1) * np.minimum((.62 - t) / .05, 1) * .32
    n = int(3.2 * SR)
    tt = np.arange(n) / SR
    cr = noise(3.2, 1100, 0) * .23 * np.minimum(tt / .18, 1) * np.minimum((3.2 - tt) / 1.8, 1) * (1 + .25 * np.sin(tt * 19) * np.sin(tt * 7))
    n2 = int(6 * SR)
    amb = noise(6, 700, 0) * .06
    f = np.linspace(0, 1, SR)
    amb[:SR] = amb[:SR] * f + amb[-SR:] * (1 - f)
    amb = amb[:-SR]
    k = drum('k')
    S = {
        'click': seq(['A5', 'E6'], .03, .5, .2, 1.5), 'back': seq(['E5', 'A4'], .035, .5, .2, 1.5), 'blip': seq(['B5'], .022, .5, .1, 1),
        'kick': pad((0, k * .9), (0, noise(.09, 3000, 45) * .4)), 'pass': pad((0, k * .5), (0, noise(.05, 4000, 70) * .25)),
        'power_kick': pad((0, k), (.02, noise(.7, 900, 5) * .55), (.02, sweep(900, 70, .6) * .8)),
        'whistle': wh, 'whistle3': pad((0, wh[:int(.25 * SR)]), (.32, wh[:int(.25 * SR)]), (.64, pad((0, wh), (.5, wh)))),
        'cheer': cr, 'crowd': amb, 'dribble': pad((0, sweep(420, 900, .12)), (.1, sweep(500, 1200, .14))),
        'tackle': pad((0, noise(.22, 1200, 16) * .5), (.02, k * .8)), 'charge': sweep(110, 1500, .75) * .7,
        'save': pad((0, noise(.14, 1600, 26) * .6), (0, k)), 'fail': seq(['E4', 'D#4', 'D4', 'C#4'], .11, .5, .22),
        'levelup': seq(['C5', 'E5', 'G5', 'C6', 'E6', 'G6'], .075), 'learn': seq(['D5', 'A5', 'F#5', 'D6', 'A6'], .09),
        'goal': pad((0, cr), (.05, seq(['G5', 'G5', 'G5', 'C6', 'B5', 'C6', 'E6'], .11, .25, .3, 5))),
        'good': seq(['E5', 'B5'], .06), 'perfect': seq(['E5', 'B5', 'E6'], .06), 'swoosh': noise(.35, 2000, 9, .1) * .5,
        'cutin': pad((0, noise(.4, 2500, 8) * .4), (0, sweep(200, 1600, .22) * .7)),
    }
    for k2, y in S.items():
        save('sfx_' + k2, y, 3)


if __name__ == '__main__':
    todo = (m_match, m_boss, m_title, m_hub, m_story, m_town, m_island, m_sad, m_win, sfx)
    with ThreadPoolExecutor(4) as ex:
        for f in [ex.submit(g) for g in todo if len(sys.argv) < 2 or g.__name__ in sys.argv[1:]]:
            f.result()
