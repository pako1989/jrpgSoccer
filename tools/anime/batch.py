"""Coda di lavoro: un solo caricamento del modello, salta cio' che esiste gia'.
Righe della coda: 'base id [seed]' oppure 'expr id'. La coda si rilegge a ogni passo, cosi' si puo' cambiare al volo."""
import os,sys,time
from diffusers import StableDiffusionXLImg2ImgPipeline,StableDiffusionXLInpaintPipeline
from pipe import *
import auto,i2i,expr
q=load(False);I=StableDiffusionXLImg2ImgPipeline(**q.components,add_watermarker=False);X=StableDiffusionXLInpaintPipeline(**q.components,add_watermarker=False)
I.set_progress_bar_config(disable=True);X.set_progress_bar_config(disable=True)
NEED=auto.exprs();MAIN='leo nico mira bruno dario fal10 nonna mister'.split()
os.makedirs('base',exist_ok=True)
def src(k): return f'i2i/{k}_92_3.png' if k in MAIN and not os.path.exists(f'hd/{k}.png') else f'hd/{k}.png'
os.makedirs('hd',exist_ok=True)
while True:
    todo=None
    for l in open('coda.txt').read().split('\n'):
        w=l.split()
        if not w: continue
        if w[0]=='base' and not os.path.exists(f'hd/{w[1]}.png'): todo=w;break
        if w[0]=='expr' and os.path.exists(src(w[1])) and [e for e in expr.EX if e in NEED[w[1]] and not os.path.exists(f'expr/{w[1]}_{e}.png')]: todo=w;break
        if w[0]=='bg' and not os.path.exists(f'bgs/{w[1]}.png'): todo=w;break
        if w[0]=='pose' and not os.path.exists(f'pose/{w[1]}.png'): todo=w;break
        if w[0]=='spec' and not os.path.exists(f'spec/{w[1]}_{w[2]}.png'): todo=w;break
    if not todo: print('coda finita',flush=True);break
    k=todo[1];print(time.strftime('%H:%M'),*todo,flush=True)
    if todo[0]=='base': i2i.i2i(I,i2i.template(k),auto.prompt(k),int(todo[2]) if len(todo)>2 else 3,.92,steps=23,neg=auto.neg(k)).save(f'hd/{k}.png')
    elif todo[0]=='bg':
        import importlib,bg;importlib.reload(bg);im,pr,st=bg.job(k);os.makedirs('bgs',exist_ok=True)
        i2i.i2i(I,im,pr,int(todo[2]) if len(todo)>2 else 1,st,steps=26,neg=bg.NEG).save(f'bgs/{k}.png')
    elif todo[0]=='pose':
        import importlib,poses;importlib.reload(poses);im,pr,st=poses.job(k);os.makedirs('pose',exist_ok=True)
        i2i.i2i(I,im,pr,int(todo[2]) if len(todo)>2 else 1,float(todo[3]) if len(todo)>3 else st,steps=26,neg=poses.NEG).save(f'pose/{k}.png')
    elif todo[0]=='expr': expr.run(X,k,src(k),'expr',[e for e in expr.EX if e in NEED[k]])
    else:
        import importlib,special;importlib.reload(special)
        gen(q,special.prompt(k),int(todo[2]),w=1216,h=704,steps=24,cfg=5.5,neg=special.neg(k)).save(f'spec/{k}_{todo[2]}.png')
