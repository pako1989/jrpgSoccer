"""Teste per gli sprite, ritagliate dai ritratti: viso, capelli, niente collo ne' spalle."""
import sys,os,cv2,numpy as np
from PIL import Image
from cut import cutout
from expr import face
S=288  # lato; il viso (riquadro del rilevatore) e' largo S*.5 ed e' centrato in basso
def head(src,base=None):
    im=Image.open(src).convert('RGB');x,y,w,h=face(Image.open(base or src));c=np.asarray(cutout(im)).copy()
    H,W=c.shape[:2];yy,xx=np.mgrid[:H,:W].astype('float32');cx,cy=x+w/2,y+h*.5
    hsv=cv2.cvtColor(c[...,:3],cv2.COLOR_RGB2LAB).astype('float32')
    top=(c[...,3]>250)&(yy<y+h*.12)&(yy>y-h*.25)&(abs(xx-cx)<w*.4);hair=np.median(hsv[top],0) if top.sum()>50 else np.array([0,128,128.])
    chin=y+h*.97
    jaw=(((xx-cx)/(w*.5))**2+((yy-(y+h*.42))/(h*.56))**2)<1
    keep=(yy<y+h*.62)|jaw
    d=np.linalg.norm((hsv-hair)*np.array([.6,1.6,1.6]),axis=-1);hairpx=(d<38)&(yy<chin+h*.12)&(abs(xx-cx)>w*.2)
    m=(keep|hairpx).astype('uint8');m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((5,5)))
    n,l,st,_=cv2.connectedComponentsWithStats(m*(c[...,3]>40).astype('uint8'));m=(l==l[int(cy),int(cx)]).astype('float32')
    c[...,3]=(c[...,3]*cv2.GaussianBlur(m,(0,0),1.2)).astype('uint8')
    s=w/(S*.5);x0=cx-S*s/2;y0=y+h*.5-S*s*.58
    M=np.float32([[1/s,0,-x0/s],[0,1/s,-y0/s]]);p=c.astype('float32');p[...,:3]*=p[...,3:]/255
    o=cv2.warpAffine(p,M,(S,S),flags=cv2.INTER_AREA);o[...,:3]=np.where(o[...,3:]>0,o[...,:3]*255/np.maximum(o[...,3:],1),0)
    return Image.fromarray(o.clip(0,255).astype('uint8'),'RGBA')
if __name__=='__main__':
    from corpi import *
    sets=[('leo','kick3','shout','#eebb92'),('nico','run0','determined','#f8d2b0'),('mira','run0','happy','#eebb92'),('bruno','kick3','shout','#eebb92')]
    A=Image.new('RGBA',(W*4,H),(90,150,90,255))
    for i,(k,n,e,sk) in enumerate(sets):
        im,d=work(n);c=color(im,'#f07a20','#1d2f6b','#f07a20',sk);A.paste(c,(i*W,0),c)
        hd=head(f'expr/{k}_{e}.png',f'i2i/{k}_92_3.png');z=(27*K)/(S*.5);hd=hd.resize((int(S*z),)*2,Image.LANCZOS)
        hd=hd.rotate(-d['rot'],Image.BICUBIC,center=(S*z/2,S*z*.58));A.paste(hd,(int(i*W+d['head'][0]*W-S*z/2),int(d['head'][1]*H-S*z*.62)),hd)
    A.resize((1760,420)).save('/tmp/a.png')
