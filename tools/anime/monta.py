"""Porta nel gioco tutto cio' che e' pronto: ritratti, teste, sfondi, illustrazioni, corpi."""
import os,json,glob,sys
from PIL import Image
import auto
from post import save,box
from cut import cutout
G='/home/user/jrpgsoccer/';A=G+'assets/'
MAIN='leo nico mira bruno dario fal10 nonna mister'.split()
def src(k): return f'hd/{k}.png' if os.path.exists(f'hd/{k}.png') else f'i2i/{k}_92_3.png'
def newer(a,b): return not os.path.exists(b) or os.path.getmtime(a)>os.path.getmtime(b)
def persone():
    from teste import head
    for k in auto.P:
        s=src(k)
        if not os.path.exists(s): continue
        b=None
        for e in ['normal','happy','determined','shout','shock','sad']:
            f=s if e=='normal' else f'expr/{k}_{e}.png'
            if not os.path.exists(f): continue
            o=f'portraits_hd/{k}_{e}.webp'
            if newer(f,A+o):
                b=b or box(Image.open(s));save(cutout(Image.open(f).convert('RGB')).crop(b).resize((640,640),Image.LANCZOS),o)
            o=f'heads/{k}_{e}.webp'
            if e!='shock' and (e=='normal' or auto.P[k].get('role')) and newer(f,A+o): save(head(f,s).resize((256,256),Image.LANCZOS),o)
def piccoli_():
    from piccoli import foglio
    for k in auto.P:
        f=A+f'heads/{k}_normal.webp'
        if os.path.exists(f) and newer(f,A+f'field_hd/{k}.webp'): save(foglio(k),f'field_hd/{k}.webp',92)
def sfondi():
    for f in glob.glob('bgs/*.png'):
        if 'map_' in f: continue
        o='bg_hd/'+os.path.basename(f)[:-4]+'.webp'
        if newer(f,A+o): save(Image.open(f).convert('RGB'),o,92)
def corpi_():
    from corpi import work,G as GA
    P={}
    need=list(GA.POSES);gk={'dive0','dive1','catch'}
    for n in [x for x in need if x not in gk]+['gk_dive0','gk_dive1','gk_catch','gk_ready']:
        if not os.path.exists(f'pose/{n}.png'): print('manca posa',n);return
    for f in sorted(glob.glob('pose/*.png')):
        n=os.path.basename(f)[:-4];im,d=work(n);d['e']=GA.POSES[n.replace('gk_','')]['e'];P[n]=d
        save(im.resize((1320,630),Image.LANCZOS),f'bodies/{n}.webp')
    json.dump(P,open(G+'data/bodies.json','w'),indent=0)
def speciali():
    # scelte.txt: 'tecnica seme' per riga, solo i disegni gia' controllati
    for l in open('scelte.txt').read().split('\n'):
        if not l.strip(): continue
        t,n=l.split();f=f'spec/{t}_{n}.png'
        if newer(f,A+f'specials/{t}.webp'): save(Image.open(f).convert('RGB'),f'specials/{t}.webp',90)
if __name__=='__main__':
    w=sys.argv[1:] or ['persone','sfondi']
    for x in w: globals()[x]()
