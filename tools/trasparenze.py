"""Comprime la trasparenza delle immagini gia' importate da Godot, dove pesa un terzo del totale.

I colori non si toccano: nei blocchi WebP dentro i file .ctex si sostituisce solo il pezzo ALPH con uno a meno livelli.
Si lancia dopo l'importazione (lo fa export_apk.sh); rifarlo non cambia nulla.
"""
import glob
import hashlib
import io
import os
import re
import struct
from concurrent.futures import ProcessPoolExecutor

from PIL import Image

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
QUALITY = 40                  # 100 = senza perdita


def chunks(b):
    i, out = 12, []
    while i + 8 <= len(b):
        n = struct.unpack('<I', b[i + 4:i + 8])[0]
        out.append((b[i:i + 4], b[i + 8:i + 8 + n]))
        i += 8 + n + (n & 1)
    return out


def slim(b):
    """Lo stesso WebP con un ALPH piu' piccolo, o lui stesso se non c'e' niente da guadagnare."""
    old = chunks(b)
    if b[:4] != b'RIFF' or b'ALPH' not in dict(old) or b'VP8 ' not in dict(old):
        return b
    q = io.BytesIO()
    Image.open(io.BytesIO(b)).convert('RGBA').save(q, 'WEBP', quality=1, alpha_quality=QUALITY, method=6)
    new = dict(chunks(q.getvalue())).get(b'ALPH')
    if new is None or len(new) >= len(dict(old)[b'ALPH']) * .97:
        return b
    body = b'WEBP' + b''.join(k + struct.pack('<I', len(v)) + v + b'\0' * (len(v) & 1) for k, v in ((k, new if k == b'ALPH' else v) for k, v in old))
    return b'RIFF' + struct.pack('<I', len(body)) + body


def work(imp):
    p = re.search(r'path="res://([^"]+\.ctex)"', open(imp).read())
    p = p and os.path.join(R, p[1])
    if not p or not os.path.exists(p):
        return 0
    b = open(p, 'rb').read()
    head = 36 + 16                # intestazione GST2, poi formato, misure e numero di mipmap
    fmt, _, _, mips, _ = struct.unpack('<IHHII', b[36:52])
    if b[:4] != b'GST2' or fmt != 2:      # solo WebP
        return 0
    out, i = [b[:head]], head
    for _ in range(mips + 1):
        n = struct.unpack('<I', b[i:i + 4])[0]
        s = slim(b[i + 4:i + 4 + n])
        out.append(struct.pack('<I', len(s)) + s)
        i += 4 + n
    assert i == len(b), imp
    new = b''.join(out)
    if new == b:
        return 0
    open(p, 'wb').write(new)
    m = p[:-5] + '.md5'           # altrimenti Godot lo crede rovinato e lo rifa'
    t = open(m).read()
    open(m, 'w').write(re.sub(r'dest_md5="\w+"', 'dest_md5="%s"' % hashlib.md5(new).hexdigest(), t))
    return len(b) - len(new)


if __name__ == '__main__':
    files = [f for d in ('field_hd', 'portraits_hd', 'heads', 'specials', 'bodies', 'map_hd') for f in glob.glob(f'{R}/assets/{d}/*.import')]
    with ProcessPoolExecutor() as ex:
        saved = list(ex.map(work, files, chunksize=8))
    print('trasparenze: %d file, %.1f MB in meno' % (sum(x > 0 for x in saved), sum(saved) / 1e6))
