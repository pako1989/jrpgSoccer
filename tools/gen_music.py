"""Musiche e pubblico, sintetizzati da zero: chitarre, archi, basso, fiati e batteria, in stereo.

Le melodie dei primi brani stanno in gen_audio.py; qui si riarrangiano e se ne aggiungono altre.
Ogni brano fa due giri con strumenti diversi. Quelli da partita hanno anche una seconda traccia
(_hot) lunga uguale, che il gioco alza quando l'azione si scalda (scripts/snd.gd).
Uso: python3 tools/gen_music.py [match boss world dream title hub story town island sad win crowd]
"""
import functools
import os
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np

import gen_audio as ga
from gen_audio import chord, hz, midi

SR = 44100
rs = np.random.RandomState(7)


# ------------------------------------------------------------------ strumenti

def filt(y, lo=0.0, hi=20000.0, slope=2):
    """Passa banda morbido in frequenza."""
    k = len(y)
    f = np.fft.rfftfreq(k, 1 / SR)
    g = 1 / (1 + (f / hi) ** (2 * slope)) ** .5
    if lo:
        g *= 1 / (1 + (lo / np.maximum(f, 1)) ** (2 * slope)) ** .5
    return np.fft.irfft(np.fft.rfft(y) * g, k)


def shape(n, a=.005, d=.2, s=.6, r=.05):
    t = np.arange(n) / SR
    e = np.minimum(t / a, 1) * (s + (1 - s) * np.exp(-t / d))
    k = min(n, int(r * SR))
    e[-k:] *= np.linspace(1, 0, k) ** 1.5
    return e


def pluck(f, n, bright=1.0, damp=1.6):
    """Corda pizzicata: le armoniche alte si spengono prima."""
    t = np.arange(n) / SR
    y = np.zeros(n)
    for h in range(1, 22):
        if h * f > 9000:
            break
        y += np.sin(2 * np.pi * h * f * (1 + .00006 * h * h) * t + h) * np.exp(-t * (damp + .5 * h)) * abs(np.sin(np.pi * h * .23)) / h ** (1.15 / bright)
    return y


def saw(f, n, det=0.0, vib=0.0, top=7000):
    t = np.arange(n) / SR
    ph = f * (1 + det) * t
    if vib:
        ph = ph + vib * f / 5.6 / 6.28 * (1 - np.cos(6.28 * 5.6 * t)) * np.clip(t * 3 - .5, 0, 1)
    y = np.zeros(n)
    for h in range(1, int(min(28, top / f)) + 1):
        y += np.sin(2 * np.pi * h * ph + h * det * 900) / h
    return y


@functools.lru_cache(400)
def power(m, n, mute):
    """Quinta di chitarra distorta, stoppata oppure lunga."""
    y = sum(pluck(hz(m + k), n, 1.5, 9 if mute else 1.1) * v for k, v in ((0, 1), (7, .8), (12, .6)))
    y = np.tanh(y * 5) * shape(n, .002, .5, .8, .03)
    return filt(y, 90, 3600, 3) * .5


@functools.lru_cache(400)
def lead_guitar(m, n):
    f = hz(m)
    y = saw(f, n, 0, .014) + .6 * saw(f, n, .003, .014)
    y = np.tanh(y * 1.8) * shape(n, .008, .5, .75, .05)
    return filt(y, 250, 4200, 2) * .42


@functools.lru_cache(400)
def brass(m, n):
    f = hz(m)
    y = sum(saw(f, n, d, .006, 6000) for d in (-.004, .001, .005)) / 2.2
    a = shape(n, .035, .25, .75, .07)
    return (filt(y, 120, 1500) * (1 - .55 * a) + filt(y, 120, 4200) * .55 * a) * a * .42


@functools.lru_cache(400)
def flute(m, n):
    t = np.arange(n) / SR
    f = hz(m)
    ph = 2 * np.pi * (f * t + .006 * f / 5.2 / 6.28 * (1 - np.cos(6.28 * 5.2 * t)) * np.clip(t * 3 - .4, 0, 1))
    y = np.sin(ph) + .28 * np.sin(2 * ph) + .1 * np.sin(3 * ph)
    y += filt(np.random.RandomState(m).randn(n), f * .8, f * 2.5) * .07
    return y * shape(n, .04, .3, .8, .08) * .5


@functools.lru_cache(400)
def piano(m, n):
    y = pluck(hz(m), n, .8, 1.3) + .4 * pluck(hz(m) * 1.0012, n, .8, 1.5)
    return y * shape(n, .003, 1, .9, .08) * .75


@functools.lru_cache(400)
def nylon(m, n):
    return pluck(hz(m), n, .7, 3.0) * shape(n, .002, 1, .9, .05)


@functools.lru_cache(400)
def strings(m, n, side, a=.12):
    f = hz(m)
    r = np.random.RandomState(m * 2 + side)
    y = sum(saw(f, n, d, .007, 5000) for d in r.uniform(-.006, .006, 4)) / 3
    return filt(y, 150, 2600) * shape(n, a, 2, .9, .16) * .34


@functools.lru_cache(400)
def bass(m, n):
    y = np.tanh((saw(hz(m), n, 0, 0, 1400) + .8 * np.sin(2 * np.pi * hz(m) * np.arange(n) / SR)) * .9)
    return filt(y, 35, 900) * shape(n, .004, .35, .7, .03) * .75


@functools.lru_cache(40)
def drum(k):
    t = np.arange(int({'k': .3, 's': .3, 'h': .07, 'o': .32, 'c': 1.8, 't': .35, 'u': .4, 'b': .22}[k] * SR)) / SR
    x = np.random.RandomState(ord(k)).randn(len(t))
    if k == 'k':
        return np.tanh(np.sin(2 * np.pi * (46 * t + 5.2 * (1 - np.exp(-t * 34)))) * np.exp(-t * 11) * 1.6) * .85 + filt(x, 2500) * np.exp(-t * 180) * .25
    if k == 's':
        return filt(x, 900, 8500) * np.exp(-t * 19) * .55 + (np.sin(2 * np.pi * 192 * t) + .6 * np.sin(2 * np.pi * 330 * t)) * np.exp(-t * 26) * .45
    if k in 'ho':
        return filt(x, 7000, 15000) * np.exp(-t * (75 if k == 'h' else 13)) * .3
    if k == 'c':
        return filt(x, 3500, 14000) * np.exp(-t * 2.6) * .34
    if k == 'b':                      # spazzola, per i brani tranquilli
        return filt(x, 2500, 9000) * np.minimum(t / .02, 1) * np.exp(-t * 16) * .17
    f = 105 if k == 't' else 70       # tamburi
    return np.sin(2 * np.pi * (f * t + 2.2 * (1 - np.exp(-t * 22)))) * np.exp(-t * 9) * .8


# ------------------------------------------------------------------ mixer

class Mix:
    """Traccia circolare: quello che esce dalla fine rientra dall'inizio, quindi il giro non ha stacchi."""

    def __init__(self, sec):
        self.n = int(round(sec * SR))
        self.dry = np.zeros((2, self.n))
        self.wet = np.zeros((2, self.n))

    def add(self, at, y, v=1.0, pan=0.0, rev=.2):
        i = int(at * SR) % self.n
        ix = np.arange(i, i + len(y)) % self.n
        for c, g in ((0, np.cos((pan + 1) * np.pi / 4)), (1, np.sin((pan + 1) * np.pi / 4))):
            self.dry[c][ix] += y * v * g
            self.wet[c][ix] += y * v * g * rev

    def render(self, room=1.3):
        t = np.arange(min(self.n, int(room * 2 * SR))) / SR
        out = []
        for c in range(2):
            ir = filt(np.random.RandomState(50 + c).randn(len(t)), 200, 5000) * np.exp(-t * 5.2 / room)
            ir[:int(.012 * SR)] = 0
            ir /= np.sqrt((ir ** 2).sum())
            out.append(self.dry[c] + np.fft.irfft(np.fft.rfft(self.wet[c]) * np.fft.rfft(ir, self.n), self.n))
        return np.array(out)


def notes(s):
    t = 0.0
    for tok in s.split():
        n, _, ln = tok.partition(':')
        ln = float(ln or 1)
        if n != '-':
            yield t, midi(n), ln
        t += ln


def master(y):
    """Meno bassi e piu' presenza: dall'altoparlante di un telefono sotto i 200 Hz non esce quasi niente."""
    f = np.fft.rfftfreq(y.shape[1], 1 / SR)
    db = np.interp(np.log(np.maximum(f, 20)), np.log([30, 70, 120, 260, 900, 2600, 7000, 16000]), [-14, -8, -6, -1, 0, 5, 7, 4])
    return np.fft.irfft(np.fft.rfft(y) * 10 ** (db / 20), y.shape[1])


def save(name, y, q, level):
    """Volume uguale per tutti i brani (level = valore efficace), con i picchi arrotondati."""
    y = y / np.sqrt((y ** 2).mean()) * level
    y = np.tanh(y * 1.05) * .93
    w = (y.T * 32767).astype('<i2').tobytes()
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libvorbis',
                    '-q:a', str(q), f'{ga.R}/{name}.ogg'], input=w, check=True)


def third(m, iv, root):
    """La nota dell'accordo subito sotto la melodia, per la seconda voce."""
    tones = {(root + k) % 12 for k in iv}
    for k in range(3, 10):
        if (m - k) % 12 in tones:
            return m - k
    return m - 12


def rock(name, bpm, chords, mel, first=lead_guitar, second=brass, level=.17, soft=False):
    """Brano da partita: chitarre, basso, batteria. Due giri, piu' la traccia calda."""
    b = 60 / bpm
    bars = len(chords)
    one = bars * 4 * b
    m, hot = Mix(one * 2), Mix(one * 2)
    for g in range(2):
        for i, c in enumerate(chords):
            r, iv = chord(c)
            low = r - 12 if r - 12 >= 40 else r
            t0 = g * one + i * 4 * b
            for k, p in enumerate([0, 0, 0, 12, 0, 0, 7, 12] if g else [0, 0, 0, 0, 0, 0, 7, 0]):
                m.add(t0 + k * b / 2, bass(low - 12 + p if low - 12 + p >= 28 else low + p, int(b * .47 * SR)), .62, 0, .03)
            for k, (x, mute) in enumerate([(0, 0), (1.5, 1), (2, 1), (2.5, 0), (3.5, 1)]):      # chitarre ai lati
                ln = [1.4, .4, .4, .9, .4][k]
                for side in (-1, 1):
                    m.add(t0 + x * b + (.008 if side > 0 else 0), power(low, int(ln * b * SR), mute), .23, side * .8, .1)
            for v in iv:
                for side in (0, 1):
                    m.add(t0, strings(r + 12 + v, int(4 * b * SR), side), .16 + .05 * g, side * 1.2 - .6, .5)
            fill = i % 8 == 7
            for k, ch in enumerate('k.h.s.hkk.k.s.h.' if not fill else 'k.h.s.hkk.ssttuu'):
                if ch != '.':
                    m.add(t0 + k * b / 4, drum(ch), {'h': .5, 's': .62}.get(ch, .72), {'h': .3, 't': -.3, 'u': .3}.get(ch, 0), .12 if ch != 'k' else .02)
            if i % 8 == 0:
                m.add(t0, drum('c'), .6, -.4, .2)
            # traccia calda: archi veloci, cassa doppia, chitarra che riempie
            for k in range(16):
                n = r + 24 + (iv[[0, 1, 2, 1][k % 4]] if k % 8 < 6 else iv[2])
                hot.add(t0 + k * b / 4, strings(n, int(b * .24 * SR), k % 2, .012), .4, .5 if k % 2 else -.5, .3)
                hot.add(t0 + k * b / 4, drum('h'), .4, -.35, .1)
                if k % 4 != 0:
                    hot.add(t0 + k * b / 4, drum('k'), .3, 0, 0)
            for k in range(8):
                for side in (-1, 1):
                    hot.add(t0 + k * b / 2, power(low + 12, int(b * .45 * SR), 1), .2, side * .95, .1)
            hot.add(t0 + 3 * b, drum('t'), .5, -.3, .2)
            hot.add(t0 + 3.5 * b, drum('u'), .6, .3, .2)
        for t, n, ln in notes(mel):
            at = g * one + t * b / 2
            d = int(ln * b / 2 * .97 * SR)
            y = (second if g else first)(n, d)
            m.add(at, y, .5, .08, .3)
            m.add(at + b * .75, y, .1, -.5, .4)
            root, iv = chord(chords[int(t // 8)])
            h = third(n, iv, root)
            if g:
                m.add(at, second(h, d), .28, -.35, .3)
            hot.add(at, brass(h, d), .3, .45, .35)
    dry, warm = master(m.render(1.1)), master(hot.render(1.1))
    k = level / np.sqrt((dry ** 2).mean())
    save('mus_' + name, dry, 2, level)
    save('mus_%s_hot' % name, warm, 0, min(level * .75, np.sqrt((warm ** 2).mean()) * k))


def calm(name, bpm, chords, mel, first=flute, second=piano, arp=nylon, beat='', level=.13, pad=.2):
    """Brano fuori dal campo: arpeggio, archi, una voce che cambia al secondo giro."""
    b = 60 / bpm
    one = len(chords) * 4 * b
    m = Mix(one * 2)
    for g in range(2):
        for i, c in enumerate(chords):
            r, iv = chord(c)
            low = r - 12 if r - 12 >= 38 else r
            t0 = g * one + i * 4 * b
            m.add(t0, bass(low, int(1.9 * b * SR)), .42, 0, .05)
            m.add(t0 + 2 * b, bass(low + (7 if i % 2 else 0), int(1.8 * b * SR)), .36, 0, .05)
            tones = [0, iv[1], iv[2], 12, 12 + iv[1], 12, iv[2], iv[1]]
            for k, p in enumerate(tones):
                m.add(t0 + k * b / 2, arp(r + 12 + p if r < 52 else r + p, int(1.4 * b * SR)), .22 if k % 2 else .28, -.45 + .12 * k, .3)
            for v in iv:
                for side in (0, 1):
                    m.add(t0, strings(r + 12 + v, int(4.1 * b * SR), side, .35), pad * (.7 + .5 * g), side * 1.4 - .7, .6)
            for k, ch in enumerate(beat):
                if ch != '.':
                    m.add(t0 + k * b / 4, drum(ch), .34 if ch in 'hb' else .4, .25 if ch in 'hb' else 0, .15)
        for t, n, ln in notes(mel):
            at = g * one + t * b / 2
            d = int(ln * b / 2 * SR)
            y = (second if g else first)(n, d if (second if g else first) is flute else int(d * 1.6))
            m.add(at, y, .46, .1, .45)
            m.add(at + b, y, .07, -.5, .5)
            if g:
                root, iv = chord(chords[int(t // 8)])
                m.add(at, flute(third(n, iv, root), d), .18, -.4, .5)
    save('mus_' + name, master(m.render(1.9)), 2, level)


# ------------------------------------------------------------------ melodie

def old(name):
    """Accordi e melodia di un brano di gen_audio.py."""
    got = []
    keep, ga.song = ga.song, lambda n, bpm, ch, mel, dr, *a, **k: got.append((bpm, ch, mel))
    getattr(ga, 'm_' + name)()
    ga.song = keep
    return got[0]


WORLD = (160, 'Dm Bb F C Dm Bb Gm A Bb C F Dm Gm Bb C A'.split(),
         'D5:3 E5:1 F5:2 A5:2 D6:3 C6:1 Bb5:2 F5:2 A5:4 C6:2 A5:2 G5:6 E5:2 '
         'D5:3 E5:1 F5:2 A5:2 D6:2 F6:2 D6:2 Bb5:2 G5:3 A5:1 Bb5:2 D6:2 C#6:4 E6:4 '
         'F6:3 D6:1 Bb5:4 E6:3 C6:1 G5:4 A5:2 C6:2 F6:4 E6:1 D6:1 A5:2 F5:4 '
         'Bb5:3 A5:1 G5:2 D5:2 F5:2 Bb5:2 D6:4 E6:3 D6:1 C6:2 G5:2 A5:2 C#6:2 E6:4')
DREAM = (138, 'Em C G D Em C Am B7 C D G Em Am C D B7'.split(),
         'B4:2 E5:2 G5:4 E5:2 G5:2 C6:4 B5:3 A5:1 G5:2 D5:2 F#5:6 A5:2 '
         'B5:3 A5:1 G5:2 E5:2 C6:3 B5:1 G5:4 A5:2 C6:2 E6:4 D#6:6 -:2 '
         'E6:3 D6:1 C6:2 G5:2 D6:3 C6:1 A5:2 F#5:2 B5:2 D6:2 G6:4 F#6:1 E6:1 B5:2 G5:4 '
         'C6:3 B5:1 A5:2 E5:2 G5:2 C6:2 E6:4 D6:2 A5:2 F#5:2 A5:2 B5:4 D#6:4')


# ------------------------------------------------------------------ pubblico

def voices(sec, n, f0, f1, formants, seed, up=.15, down=.6):
    """Tante persone che gridano una vocale, ognuna con la sua altezza e il suo ritardo."""
    r = np.random.RandomState(seed)
    k = int(sec * SR)
    out = np.zeros((2, k))
    t = np.arange(k) / SR
    for _ in range(n):
        base = r.uniform(.75, 1.35) * (2 if r.rand() < .4 else 1)
        late = r.uniform(0, .16)
        glide = f0 + (f1 - f0) * np.clip((t - late) / (sec * .7), 0, 1)
        f = base * glide * (1 + .012 * np.sin(6.28 * r.uniform(4, 7) * t + r.uniform(0, 6)))
        ph = 2 * np.pi * np.cumsum(f) / SR
        mid = base * (f0 + f1) / 2
        y = np.zeros(k)
        for h in range(1, 18):
            fr = h * mid
            if fr > 4500:
                break
            y += np.sin(h * ph + r.uniform(0, 6)) * sum(a * np.exp(-((fr - c) / w) ** 2) for c, w, a in formants)
        e = np.clip((t - late) / up, 0, 1) * np.clip((sec - t - r.uniform(0, .3)) / down, 0, 1)
        p = r.uniform(0, 1)
        out[0] += y * e * np.sqrt(p)
        out[1] += y * e * np.sqrt(1 - p)
    return out / np.sqrt(n)


A = [(750, 220, 1), (1250, 260, .7), (2700, 500, .25)]
O = [(450, 160, 1), (850, 200, .7), (2600, 400, .08)]


def hiss(sec, lo, hi, seed):
    return np.array([filt(np.random.RandomState(seed + c).randn(int(sec * SR)), lo, hi) for c in range(2)])


def crowd():
    n = int(12 * SR)
    t = np.arange(n) / SR
    m = Mix(12)                       # mormorio continuo, senza stacchi
    r = np.random.RandomState(3)
    for i in range(70):               # gridolini sparsi
        y = voices(r.uniform(.3, .8), 1, r.uniform(130, 210), r.uniform(120, 230), A if r.rand() < .6 else O, i, .06, .2)
        m.add(r.uniform(0, 12), y.sum(0), .12, r.uniform(-.9, .9), .8)
    sea = np.zeros((2, n))
    for c in range(2):
        x = np.random.RandomState(20 + c).randn(n)
        sea[c] = filt(x, 250, 1600) * (1 + .25 * np.sin(2 * np.pi * t / 6 + c) + .15 * np.sin(2 * np.pi * t / 2.4))
    save('sfx_crowd', m.render(1.6) + sea * .32, 3, .07)
    env = lambda s, u, d: np.minimum(np.arange(int(s * SR)) / SR / u, 1) * np.minimum((s - np.arange(int(s * SR)) / SR) / d, 1)
    goal = voices(3.6, 46, 210, 235, A, 1, .12, 2.2) + hiss(3.6, 700, 5000, 1) * .5 * env(3.6, .15, 2.4)
    save('sfx_roar', goal * env(3.6, .05, 1.6), 3, .13)
    ooh = voices(1.7, 34, 230, 150, O, 2, .12, .9) + hiss(1.7, 400, 1800, 5) * .12 * env(1.7, .1, 1)
    save('sfx_ooh', ooh, 3, .13)
    clap = np.zeros((2, int(2.9 * SR)))
    for x in (0, .42, .84, 1.05, 1.26, 1.68, 1.89, 2.1, 2.31):      # il ritmo battuto dai tifosi
        for i in range(26):
            k = int(.05 * SR)
            a = int((x + r.uniform(0, .035)) * SR)
            y = filt(r.randn(k), 900, r.uniform(2500, 5000)) * np.exp(-np.arange(k) / SR * 90)
            p = r.uniform(0, 1)
            clap[0, a:a + k] += y * p
            clap[1, a:a + k] += y * (1 - p)
    save('sfx_clap', clap, 3, .09)


TODO = {
    'match': lambda: rock('match', *old('match')),
    'boss': lambda: rock('boss', *old('boss'), first=brass, second=lead_guitar, level=.18),
    'world': lambda: rock('world', *WORLD, first=brass, second=lead_guitar),
    'dream': lambda: rock('dream', *DREAM, first=flute, second=brass, level=.16),
    'title': lambda: rock('title', *old('title'), first=lead_guitar, second=brass, level=.15),
    'hub': lambda: calm('hub', *old('hub'), beat='k.h.s.h.k.k.s.h.', second=flute, first=piano),
    'story': lambda: calm('story', *old('story'), first=piano, second=flute, level=.11),
    'town': lambda: calm('town', *old('town'), beat='k...b...k.k.b...'),
    'island': lambda: calm('island', *old('island'), first=nylon, second=flute, beat='k..hb.k.k..hb.h.'),
    'sad': lambda: calm('sad', *old('sad'), first=piano, second=flute, level=.1, pad=.28),
    'win': lambda: rock('win', *old('win'), first=brass, second=lead_guitar, level=.15),
    'crowd': crowd,
}

if __name__ == '__main__':
    names = sys.argv[1:] or list(TODO)
    for bpm, ch, mel in (WORLD, DREAM):
        assert sum(float(x.partition(':')[2] or 1) for x in mel.split()) == len(ch) * 8
    with ProcessPoolExecutor(4) as ex:
        for f in [ex.submit(os.system, f'"{sys.executable}" "{__file__}" {n}') for n in names] if len(names) > 1 else []:
            f.result()
    if len(names) == 1:
        TODO[names[0]]()
    for n in ('title', 'win'):       # fuori dalla partita la traccia calda non serve
        p = f'{ga.R}/mus_{n}_hot.ogg'
        if os.path.exists(p):
            os.remove(p)
