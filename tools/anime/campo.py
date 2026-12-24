"""Campo visto dall'alto, dipinto: stesse misure del campo di gioco (1840x1200 unita'), 1.5 pixel per unita'."""
import numpy as np,cv2,random,sys
from PIL import Image,ImageDraw,ImageFilter
K=1.5;SS=2;M=120;w,h=1840,1200;Z=K*SS
rs=np.random.RandomState(3);r=random.Random(5)
def noise(s,seed):
    q=np.random.RandomState(seed).rand(int(h*K/s)+2,int(w*K/s)+2).astype('float32');return cv2.resize(q,(int(w*K),int(h*K)),interpolation=cv2.INTER_CUBIC)-.5
W,H=int(w*K),int(h*K)
xx=(np.arange(W)/K-M)/100;st=np.clip(np.sin(xx*np.pi)*14,-1,1)*.5+.5
a=np.array([66,152,62],'float32')*(1-st[None,:,None])+np.array([92,182,72],'float32')*st[None,:,None];a=np.repeat(a,H,0)
a*=(1+.16*noise(260,1)+.10*noise(60,2)+.07*noise(9,4))[...,None]
a[...,0]+=16*noise(180,7);a[...,2]-=10*noise(140,8)
# fili d'erba: pennellate corte chiare e scure
g=Image.new('L',(W,H),128);d=ImageDraw.Draw(g)
for i in range(60000):
    x,y=r.random()*W,r.random()*H;l=3+r.random()*6;d.line([(x,y),(x+r.uniform(-2,2),y-l)],fill=r.choice([96,108,150,164]),width=1)
a*=(1+(np.asarray(g.filter(ImageFilter.GaussianBlur(.5))).astype('float32')-128)/128*.42)[...,None]
# righe di gesso
L=Image.new('L',(int(w*Z),int(h*Z)),0);d=ImageDraw.Draw(L);z=lambda *v:[q*Z for q in v];lw=int(4*Z)
d.rectangle(z(M,M,M+1600,M+960),outline=255,width=lw);d.line(z(M+800,M,M+800,M+960),fill=255,width=lw)
d.ellipse(z(M+670,M+350,M+930,M+610),outline=255,width=lw);d.ellipse(z(M+793,M+473,M+807,M+487),fill=255)
for s in(0,1):
    X=lambda v:M+(v if s==0 else 1600-v)
    for x,y in((90,150),(250,270)):d.rectangle(z(min(X(0),X(x)),M+480-y,max(X(0),X(x)),M+480+y),outline=255,width=lw)
    d.ellipse(z(X(175)-6,M+474,X(175)+6,M+486),fill=255);d.arc(z(X(175)-125,M+355,X(175)+125,M+605),*((-52,52) if s==0 else(128,232)),fill=255,width=lw)
    for y in(M,M+960):
        c=(X(0),y);d.arc(z(c[0]-18,c[1]-18,c[0]+18,c[1]+18),0,360,fill=255,width=lw)
d2=np.zeros((h,w),'uint8');mask=np.asarray(L.resize((W,H),Image.LANCZOS)).astype('float32')/255
ins=np.zeros((H,W),bool);ins[int((M-3)*K):int((M+963)*K),int((M-3)*K):int((M+1603)*K)]=True;mask*=ins
mask*=np.clip(.92+.5*noise(14,11)+.5*noise(4,12),.55,1);a=a*(1-mask[...,None])+np.array([246,250,240])*mask[...,None]
im=Image.fromarray(a.clip(0,255).astype('uint8')).resize((W*SS,H*SS),Image.BILINEAR);d=ImageDraw.Draw(im)
R=lambda x0,y0,x1,y1,c:d.rectangle(z(x0,y0,x1,y1),fill=c)
for s in(0,1):
    X=lambda v:M+(v if s==0 else 1600-v);x0,x1=sorted((X(0),X(-46)))
    sh=Image.new('RGBA',im.size,(0,0,0,0));ImageDraw.Draw(sh).rectangle(z(x0+4,M+398,x1+4,M+574),fill=(10,40,20,70));im.paste(sh,(0,0),sh);d=ImageDraw.Draw(im)
    for i in range(0,47,5):d.line(z(x0+i,M+396,x0+i,M+564),fill=(226,236,232),width=2)
    for j in range(M+396,M+565,5):d.line(z(x0,j,x1,j),fill=(226,236,232),width=2)
    d.rounded_rectangle(z(x0-2,M+392,x1+2,M+568),radius=5*Z,outline=(120,130,150),width=int(6.5*Z));d.rounded_rectangle(z(x0-1,M+393,x1+1,M+567),radius=5*Z,outline=(255,255,255),width=int(4.5*Z))
# tribuna in alto con il pubblico
R(0,0,w,80,(58,54,84))
hair=['#2a2230','#5a3a24','#c98a3a','#efc24a','#8a3a2a','#3a4a7a','#d8d8e0','#7a4bb0'];sk=['#f8d2b0','#eebb92','#cf9468','#8a5a3c'];cl=['#f07a20','#2f6fd0','#d8443a','#f0c040','#2f9e5b','#ffffff','#7a5bc0','#e86a9a']
for row in range(6):
    y=2+row*14;R(0,y+13,w,y+15,(74,70,104))
    for x in range(-6,w+8,12):
        if r.random()<.1:continue
        X0=x+r.uniform(-2,2)+(6 if row%2 else 0);Y0=y+r.uniform(-1.5,1.5);c=r.choice(cl);s=r.choice(sk);hh=r.choice(hair)
        if r.random()<.25:
            for q in(-1,1):d.line(z(X0+q*4,Y0+11,X0+q*6,Y0+1),fill=s,width=int(2.2*Z))
        d.ellipse(z(X0-5.4,Y0+8,X0+5.4,Y0+22),fill=c);d.ellipse(z(X0-4.4,Y0+.5,X0+4.4,Y0+10),fill=hh);d.ellipse(z(X0-3.5,Y0+3.4,X0+3.5,Y0+10.4),fill=s)
R(0,76,w,82,(222,228,240));R(0,81,w,83,(140,150,175))
cols=['#e0503a','#2f7ad8','#f2c23a','#2fa866'];
for i,x in enumerate(range(0,w,115)):
    R(x,83,x+113,103,cols[i%4]);R(x,83,x+113,87,tuple(min(255,v+45) for v in bytes.fromhex(cols[i%4][1:])))
    cx=x+57
    for q in(-30,0,30):
        p=[(cx+q+7*np.sin(t*np.pi/5)*(1 if t%2==0 else .45),95-7*np.cos(t*np.pi/5)*(1 if t%2==0 else .45)) for t in range(10)];d.polygon([(u*Z,v*Z) for u,v in p],fill=(255,255,255))
sh=Image.new('L',im.size,0);ImageDraw.Draw(sh).rectangle(z(0,103,w,112),fill=110);im.paste((20,60,30),(0,0),sh.filter(ImageFilter.GaussianBlur(5)))
R(0,h-48,w,h,(120,126,150));R(0,h-48,w,h-43,(232,236,246))
for x in range(0,w,46):R(x+44,h-43,x+45.5,h,(98,104,130))
im=im.resize((W,H),Image.LANCZOS)
if __name__=='__main__':
    sys.path.insert(0,'/home/user/gen');from post import save
    save(im,'bg_hd/pitch.webp',93);im.crop((0,300,1300,1100)).save('/tmp/a.png')
