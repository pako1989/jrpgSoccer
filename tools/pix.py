"""Piccola libreria di disegno: forme vettoriali con ombre a due toni, ridotte a pixel art."""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SS = 4  # supersampling
INK = (30, 22, 40)


def rgb(h):
    if isinstance(h, str):
        h = h.lstrip('#')
        return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
    return tuple(h)


def mix(a, b, t):
    a, b = rgb(a), rgb(b)
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def shade(c, k=0.34):
    return mix(c, (40, 20, 80), k)


def light(c, k=0.4):
    return mix(c, (255, 250, 225), k)


def curve(pts, closed=True, n=8):
    """Catmull-Rom attraverso i punti; un punto (x, y, 1) resta uno spigolo vivo."""
    out = []
    m = len(pts)
    rng = range(m if closed else m - 1)
    for i in rng:
        g = (lambda k: pts[k % m]) if closed else (lambda k: pts[max(0, min(m - 1, k))])
        p1, p2 = g(i), g(i + 1)
        p0 = p1 if len(p1) > 2 else g(i - 1)
        p3 = p2 if len(p2) > 2 else g(i + 2)
        for s in range(n):
            t = s / n
            out.append(tuple(0.5 * (2 * p1[a] + (p2[a] - p0[a]) * t + (2 * p0[a] - 5 * p1[a] + 4 * p2[a] - p3[a]) * t * t
                                    + (3 * p1[a] - p0[a] - 3 * p2[a] + p3[a]) * t ** 3) for a in (0, 1)))
    if not closed:
        out.append(tuple(pts[-1][:2]))
    return out


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = Image.new('RGBA', (w * SS, h * SS), (0, 0, 0, 0))
        self.m = [(1, 0, 0, 0, 1, 0)]

    # trasformazioni
    def push(self, x=0, y=0, rot=0, sx=1, sy=None):
        sy = sx if sy is None else sy
        c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
        a = (c * sx, -s * sy, x, s * sx, c * sy, y)
        b = self.m[-1]
        self.m.append((b[0] * a[0] + b[1] * a[3], b[0] * a[1] + b[1] * a[4], b[0] * a[2] + b[1] * a[5] + b[2],
                       b[3] * a[0] + b[4] * a[3], b[3] * a[1] + b[4] * a[4], b[3] * a[2] + b[4] * a[5] + b[5]))

    def pop(self):
        self.m.pop()

    def P(self, p):
        a = self.m[-1]
        return ((a[0] * p[0] + a[1] * p[1] + a[2]) * SS, (a[3] * p[0] + a[4] * p[1] + a[5]) * SS)

    def _bbox(self, q, pad):
        xs, ys = [p[0] for p in q], [p[1] for p in q]
        W, H = self.img.size
        return (max(0, int(min(xs)) - pad), max(0, int(min(ys)) - pad), min(W, int(max(xs)) + pad), min(H, int(max(ys)) + pad))

    def shape(self, polys, fill, line=1.0, sh=None, off=(1.6, 1.6), hi=None, clip=None, ink=INK):
        """Disegna una o piu' forme unite: contorno, colore, ombra sul lato destro/basso."""
        if polys and not isinstance(polys[0][0], (tuple, list)):
            polys = [polys]
        qs = [[self.P(p) for p in poly] for poly in polys]
        allp = [p for q in qs for p in q]
        pad = int((line + 3) * SS)
        x0, y0, x1, y1 = self._bbox(allp, pad)
        if x1 <= x0 or y1 <= y0:
            return None
        mask = Image.new('L', (x1 - x0, y1 - y0), 0)
        d = ImageDraw.Draw(mask)
        for q in qs:
            d.polygon([(p[0] - x0, p[1] - y0) for p in q], fill=255)
        if clip is not None:
            m2 = np.minimum(np.array(mask), np.array(clip.crop((x0, y0, x1, y1))))
            mask = Image.fromarray(m2)
        if line > 0:
            k = max(3, int(line * SS) * 2 + 1)
            o = mask
            r = int(line * SS)
            while r > 0:           # dilatazione circa rotonda a passi
                s = min(r, 3)
                o = o.filter(ImageFilter.MaxFilter(s * 2 + 1))
                r -= s
            self.img.paste(ink + (255,), (x0, y0), o)
        self.img.paste(rgb(fill) + (255,), (x0, y0), mask)
        if sh is not False:
            a = np.array(mask)
            dx, dy = int(off[0] * SS), int(off[1] * SS)
            mv = np.zeros_like(a)
            H, W = a.shape
            if H > dy and W > dx:
                mv[0:H - dy, 0:W - dx] = a[dy:, dx:]
            sm = np.where((a > 0) & (mv == 0), 255, 0).astype('uint8')
            self.img.paste((rgb(sh) if sh else shade(fill)) + (255,), (x0, y0), Image.fromarray(sm))
        if hi:
            a = np.array(mask)
            dx, dy = int(off[0] * SS), int(off[1] * SS)
            mv = np.zeros_like(a)
            H, W = a.shape
            if H > dy and W > dx:
                mv[dy:, dx:] = a[0:H - dy, 0:W - dx]
            hm = np.where((a > 0) & (mv == 0), 255, 0).astype('uint8')
            self.img.paste(rgb(hi) + (255,), (x0, y0), Image.fromarray(hm))
        full = Image.new('L', self.img.size, 0)
        full.paste(mask, (x0, y0))
        return full

    def line(self, pts, col, w=1.0):
        q = [self.P(p) for p in pts]
        d = ImageDraw.Draw(self.img)
        d.line(q, fill=rgb(col) + (255,), width=max(1, int(w * SS)), joint='curve')

    def ell(self, cx, cy, rx, ry, fill, line=0, sh=False, clip=None, **k):
        pts = [(cx + rx * math.cos(t * math.pi / 14), cy + ry * math.sin(t * math.pi / 14)) for t in range(28)]
        return self.shape(pts, fill, line, sh, clip=clip, **k)

    def out(self, colors=40):
        """Riduce alla risoluzione finale con pochi colori e bordi netti."""
        a = np.asarray(self.img).astype('float32')
        H, W = self.h, self.w
        a = a.reshape(H, SS, W, SS, 4)
        al = a[..., 3].mean(axis=(1, 3))
        w = a[..., 3:4]
        c = (a[..., :3] * w).sum(axis=(1, 3)) / np.maximum(w.sum(axis=(1, 3)), 1)
        base = Image.fromarray(c.astype('uint8'), 'RGB')
        q = base.quantize(colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB')
        o = np.dstack([np.asarray(q), np.where(al > 127, 255, 0).astype('uint8')])
        o[al <= 127] = 0
        return Image.fromarray(o, 'RGBA')


def limb(p, q, r1, r2, n=7):
    """Capsula rastremata da p a q."""
    a = math.atan2(q[1] - p[1], q[0] - p[0])
    pts = []
    for i in range(n + 1):
        t = a + math.pi / 2 + math.pi * i / n
        pts.append((p[0] + r1 * math.cos(t), p[1] + r1 * math.sin(t)))
    for i in range(n + 1):
        t = a - math.pi / 2 + math.pi * i / n
        pts.append((q[0] + r2 * math.cos(t), q[1] + r2 * math.sin(t)))
    return pts
