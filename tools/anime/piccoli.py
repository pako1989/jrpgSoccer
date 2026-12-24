"""Sprite piccoli (campo e mappa) in alta definizione: corpo vettoriale liscio + testa del ritratto. Celle 192x208 (48x52 unita', 4 di margine ai lati e 8 sopra), 8 colonne x 3 righe."""
import sys,os,cv2,numpy as np
sys.path.insert(0,'/home/user/jrpgsoccer/tools')
import pix;pix.SS=12
import gen_field as F
from pix import *
from PIL import Image
import auto
Z=4
def back(h,look):
    """Nuca: la sagoma della testa con i capelli anche sul viso."""
    a=np.asarray(h).astype('float32');S=a.shape[0];yy,xx=np.mgrid[:S,:S]/S
    face=np.clip(1.25-np.sqrt(((xx-.5)/.27)**2+((yy-.60)/.27)**2),0,1);face=np.clip(face*5,0,1)
    y0=(.10,.24) if look[4]=='band' else (.20,.38)
    top=(a[...,3]>250)&(yy>y0[0])&(yy<y0[1])&(abs(xx-.5)<.14)
    if look[1] in('bald',):c=np.array(rgb(F.SKIN[look[0]]),'float32')
    elif look[1]=='coach':c=np.array(rgb(look[2]),'float32')
    else:c=np.median(a[top][:,:3],0) if top.any() else np.array(rgb(look[2]),'float32')
    sh=1.06-.55*np.clip((yy-.35)/.6,0,1)-.35*np.abs(xx-.5)+.022*np.sin(xx*70+8*yy)+.03*np.sin(xx*31)
    a[...,:3]=a[...,:3]*(1-face[...,None])+(c*sh[...,None])*face[...,None]
    return Image.fromarray(a.clip(0,255).astype('uint8'),'RGBA')
def foglio(k):
    p=auto.P[k];T=auto.D[auto.TEAM_OF[k]]
    if not p.get('role'): p,T=F.civile(p)
    h=Image.open(f'/home/user/jrpgsoccer/assets/heads/{k}_normal.webp').convert('RGBA');hb=back(h,p['look']);pos={}
    out=Image.new('RGBA',(48*Z*8,52*Z*3))
    # la testa vettoriale non si disegna: si ricorda solo dove va
    def nohead(c,*a,**k_): pos['m']=c.m[-1]
    o1,o2,o3=F.head,F.head_back,pix.Canvas.out;F.head=nohead;F.head_back=nohead;pix.Canvas.out=lambda s,c=0:s.img
    osh=pix.Canvas.shape
    def shape(s,polys,fill,*a,**kw):
        if fill==INK or (pos.get('m') is s.m[-1]):return None   # niente occhi disegnati
        a=list(a)
        if a:a[0]*=.55
        return osh(s,polys,fill,*a,**kw)
    pix.Canvas.shape=shape
    try:
        for v in range(3):
            for i,f in enumerate(F.COL):
                pos.clear();b=F.sprite(p,T,v,f).resize((40*Z,44*Z),Image.LANCZOS);im=Image.new('RGBA',(48*Z,52*Z));im.paste(b,(4*Z,8*Z))
                m=list(pos['m']);m[2]+=4;m[5]+=8;q=hb if v==2 else h;side=int(36*Z);t=q.resize((side,side),Image.LANCZOS)
                rot=np.degrees(np.arctan2(m[3],m[0]));t=t.rotate(-rot,Image.BICUBIC,center=(side/2,side*.55))
                im.alpha_composite(t,(max(0,int(m[2]*Z-side/2)),max(0,int(m[5]*Z-side*.58))),(max(0,-int(m[2]*Z-side/2)),max(0,-int(m[5]*Z-side*.58))))
                out.paste(im,(i*48*Z,v*52*Z))
    finally: F.head,F.head_back,pix.Canvas.out,pix.Canvas.shape=o1,o2,o3,osh
    return out
if __name__=='__main__':
    A=Image.new('RGBA',(1536,624*2),(80,165,70,255))
    for i,k in enumerate(['leo','nonna']):
        s=foglio(k);A.paste(s,(0,i*624),s)
    A.save('/tmp/a.png')
