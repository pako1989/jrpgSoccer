"""Espressioni: si ridisegna solo il viso (occhi, sopracciglia, bocca) del ritratto approvato."""
import sys,os,cv2,numpy as np
from PIL import Image,ImageFilter,ImageDraw
from diffusers import StableDiffusionXLInpaintPipeline
from pipe import *
import chars,auto
CAS=cv2.CascadeClassifier('/home/user/models/face/lbpcascade_animeface.xml')
EX={
"happy":"happy, ^_^, closed eyes, big smile, open mouth, raised eyebrows",
"determined":"determined, v-shaped eyebrows, serious, closed mouth, fierce eyes",
"shout":"shouting, angry, wide open mouth, teeth, v-shaped eyebrows",
"shock":"surprised, wide-eyed, small pupils, raised eyebrows, open mouth, sweatdrop",
"sad":"sad, worried, furrowed brow, looking down, half-closed eyes",
}
def face(im):
    g=cv2.cvtColor(np.asarray(im.convert('RGB')),cv2.COLOR_RGB2GRAY)
    for eq in(1,0):
        for ang in(0,8,-8,15,-15):
            r=cv2.warpAffine(g,cv2.getRotationMatrix2D((g.shape[1]/2,g.shape[0]/2),ang,1),g.shape[::-1],borderValue=210)
            f=CAS.detectMultiScale(cv2.equalizeHist(r) if eq else r,1.04,3,minSize=(320,320))
            if len(f):
                x,y,w,h=max(f,key=lambda q:q[2]);c=cv2.invertAffineTransform(cv2.getRotationMatrix2D((g.shape[1]/2,g.shape[0]/2),ang,1))@np.array([x+w/2,y+h/2,1])
                return int(c[0]-w/2),int(c[1]-h/2),int(w),int(h)
    print('viso non trovato');return 190,270,400,400
def loadx():
    q=load(False);p=StableDiffusionXLInpaintPipeline(**q.components,add_watermarker=False);p.set_progress_bar_config(disable=True);return p
def run(p,k,src,out,exprs,seed=1,st=.72,steps=24,N=640):
    im=Image.open(src).convert('RGB');x,y,w,h=face(im);print(k,'viso',x,y,w,h,flush=True)
    s=int(w*1.3);cx,cy=x+w//2,y+h//2;x0=min(max(0,cx-s//2),im.width-s);y0=min(max(0,cy-s//2),im.height-s)
    c=im.crop((x0,y0,x0+s,y0+s)).resize((N,N),Image.LANCZOS)
    m=Image.new('L',(N,N),0);d=ImageDraw.Draw(m)
    fx,fy=(cx-x0)/s*N,(cy-y0)/s*N;r=w/s*N/2
    d.ellipse((fx-r*.88,fy-r*.62,fx+r*.88,fy+r*.98),fill=255);soft=m.filter(ImageFilter.GaussianBlur(9))
    a,b,cl=auto.desc(k);hair=', '.join(t for t in b.split(', ') if not any(q in t for q in('smile','grin','smirk','serious','calm','stern','laugh','open mouth','sharp eyes')))
    for e in exprs:
        if os.path.exists(f'{out}/{k}_{e}.png'): continue
        t=time.time()
        pr=f"{a}, original, safe, solo, portrait, close-up, face, {EX[e]}, {hair}, anime coloring, game cg, {chars.Q}"
        with torch.inference_mode():
            o=p(pr,image=c,mask_image=m,strength={"happy":.9,"shock":.9,"sad":.84}.get(e,.8),width=N,height=N,negative_prompt=auto.neg(k),num_inference_steps=steps,guidance_scale=6,generator=torch.Generator().manual_seed(seed)).images[0]
        full=im.copy();full.paste(Image.composite(o,c,soft).resize((s,s),Image.LANCZOS),(x0,y0));full.save(f'{out}/{k}_{e}.png')
        print(e,'%.0fs'%(time.time()-t),flush=True)
if __name__=='__main__':
    os.makedirs('expr',exist_ok=True);p=loadx()
    for a in sys.argv[2:]:
        k,src=a.split('=');run(p,k,src,'expr',list(EX) if sys.argv[1]=='all' else sys.argv[1].split(','))
