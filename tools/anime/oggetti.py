"""Pallone (sfera vera che ruota), porta e icona in alta definizione."""
import sys,numpy as np
from PIL import Image,ImageDraw,ImageFilter
sys.path.insert(0,'/home/user/gen');from post import save
g=(1+5**.5)/2
V=np.array([(0,s,t*g) for s in(-1,1) for t in(-1,1)]+[(s,t*g,0) for s in(-1,1) for t in(-1,1)]+[(t*g,0,s) for s in(-1,1) for t in(-1,1)],float);V/=np.linalg.norm(V[0])
F=np.array([(V[i]+V[j]+V[k]) for i in range(12) for j in range(i) for k in range(j) if min(V[i]@V[j],V[j]@V[k],V[i]@V[k])>.4]);F/=np.linalg.norm(F[0])
def ball(sz,ang,ss=4):
    n=sz*ss;y,x=np.mgrid[:n,:n];x=(x+.5)/n*2-1;y=(y+.5)/n*2-1;x*=1.06;y*=1.06;r=np.hypot(x,y);z=np.sqrt(np.clip(1-r*r,0,1));N=np.stack([x,y,z],-1)
    c,s=np.cos(ang),np.sin(ang);R=np.array([[c,-s,0],[s,c,0],[0,0,1]])@np.array([[1,0,0],[0,.88,-.47],[0,.47,.88]]);Q=N@R
    p=np.sort(Q@V.T,-1);h=np.sort(Q@F.T,-1);pent=p[...,-1]>.935+.0*z
    seam=(~pent)&((h[...,-1]-h[...,-2])<.022)&(p[...,-1]<.955)
    l=np.clip(N@np.array([-.45,-.6,.66]),0,1);tone=np.where(l>.62,1,np.where(l>.3,.87,.70))
    col=np.where(pent[...,None],np.array([42,38,62]),np.where(seam[...,None],np.array([150,156,182]),np.array([255,255,255])))*tone[...,None]*np.where(pent,1,1)[...,None]
    col=np.where((l>.985)[...,None],255,col);col=np.where((r>.92)[...,None],np.array([30,24,46]),col)
    return Image.fromarray(np.dstack([col,np.where(r<=1,255,0)]).astype('uint8'),'RGBA').resize((sz,sz),Image.LANCZOS)
for u,k in((12,5),(40,5)):
    s=Image.new('RGBA',(u*k*8,u*k))
    for i in range(8): s.paste(ball(u*k,i*np.pi/4),(i*u*k,0))
    save(s,f'ui_hd/ball{u}.webp',95)
# porta di lato: 150x230 unita', 4 pixel per unita'
Z=4;im=Image.new('RGBA',(150*Z,230*Z));d=ImageDraw.Draw(im);top=lambda x:16+x*.27
for x in range(8,152,9): d.line([(x*Z,top(x)*Z),(x*Z,230*Z)],fill=(255,255,255,120),width=5)
for y in range(16,300,9): d.line([(8*Z,y*Z),(150*Z,(y+38)*Z-38*Z*max(0,(y-16)/230))],fill=(255,255,255,120),width=5)
d.line([(8*Z,17*Z),(150*Z,top(150)*Z)],fill=(235,240,250,255),width=12)
d.rounded_rectangle((0,12*Z,13*Z,234*Z),radius=10,fill=(34,28,52,255));d.rounded_rectangle((1.4*Z,13.4*Z,11.6*Z,234*Z),radius=8,fill=(255,255,255,255));d.rectangle((8.4*Z,18*Z,11.6*Z,230*Z),fill=(188,198,222,255))
save(im,'ui_hd/goal.webp',95)
# icona: Leo davanti a un'esplosione di luce
def bg(n):
    y,x=np.mgrid[:n,:n]/n-.5;a=np.arctan2(y-.1,x);r=np.hypot(x,y);ray=(np.sin(a*14)>0);c=np.where(ray[...,None],np.array([255,176,46]),np.array([240,112,32]))*(1.12-.5*r)[...,None]
    return Image.fromarray(c.clip(0,255).astype('uint8')).resize((n,n))
A='/home/user/jrpgsoccer/assets/';leo=Image.open(A+'portraits_hd/leo_determined.webp').convert('RGBA')
B=bg(432*2).resize((432,432),Image.LANCZOS).convert('RGBA')
def fig(n,s,dy):
    o=Image.new('RGBA',(n,n));l=leo.resize((s,s),Image.LANCZOS);m=Image.new('RGBA',(n,n));m.paste(l,((n-s)//2+int(s*.03),dy),l)
    e=m.getchannel('A').filter(ImageFilter.MaxFilter(7));o.paste((40,22,60,255),(0,0),e);o.alpha_composite(m);return o
fg=fig(432,330,102);B.save(A+'ui/icon_bg.png');fg.save(A+'ui/icon_fg.png')
i=B.resize((192,192),Image.LANCZOS);i.alpha_composite(fig(192,184,12));m=Image.new('L',(768,768),0);ImageDraw.Draw(m).rounded_rectangle((0,0,767,767),radius=150,fill=255);i.putalpha(m.resize((192,192),Image.LANCZOS));i.save(A+'ui/icon.png')
P=Image.new('RGBA',(1100,460),(70,150,70,255));q=Image.open(A+'ui_hd/ball40.webp').convert('RGBA');P.alpha_composite(q.crop((0,0,600,200)));P.alpha_composite(i,(20,230));f=B.copy();f.alpha_composite(fg);P.alpha_composite(f.resize((220,220)),(240,220));P.alpha_composite(im.resize((300,460)),(700,0));P.save('/tmp/a.png')
