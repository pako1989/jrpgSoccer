"""Mappa esplorabile in alta definizione: riusa i disegni di gen_map.py a scala maggiore, con terreni dipinti.
python mappa.py terreni | bozze   -> assets/map_hd/g_*.webp, mappa/<oggetto>.png
La passata anime sugli oggetti la fa batch.py con le righe 'bg map_<foglio>' (vedi job); 'python mappa.py ritaglia' li installa."""
import sys,os,random,math
sys.path.insert(0,'/home/user/jrpgsoccer/tools')
import numpy as np,cv2
from PIL import Image,ImageDraw,ImageFilter
import pix,gen_map as G
G0='/home/user/gen/mappa/'
PAD=12 # margine trasparente a sinistra, a destra e sopra, in pixel di gioco (vedi _prop in map_screen.gd)
K=2
def nz(w,h,s,seed):
    q=np.random.RandomState(seed).rand(int(h/s)+3,int(w/s)+3).astype('float32');return cv2.resize(q,(w,h),interpolation=cv2.INTER_CUBIC)-.5
class SD:
    """ImageDraw con coordinate in pixel di gioco: ogni pixel diventa un blocco di K."""
    def __init__(s,big): s.d=ImageDraw.Draw(big.i);s.k=big.k
    def bx(s,b):
        b=[v for p in b for v in p] if isinstance(b[0],(tuple,list)) else b
        return [b[0]*s.k,b[1]*s.k,(b[2]+1)*s.k-1,(b[3]+1)*s.k-1]
    def ps(s,p):
        if not isinstance(p[0],(tuple,list)): p=list(zip(p[::2],p[1::2]))
        return [((x+.5)*s.k,(y+.5)*s.k) for x,y in p]
    def rectangle(s,b,fill=None,outline=None,width=1): s.d.rectangle(s.bx(b),fill,outline,int(width*s.k))
    def rounded_rectangle(s,b,r,fill=None): s.d.rounded_rectangle(s.bx(b),r*s.k,fill)
    def ellipse(s,b,fill=None,outline=None,width=1): s.d.ellipse(s.bx(b),fill,outline,int(width*s.k))
    def pieslice(s,b,a,c,fill=None): s.d.pieslice(s.bx(b),a,c,fill)
    def arc(s,b,a,c,fill=None,width=1): s.d.arc(s.bx(b),a,c if c>a else c+360,fill,int(width*s.k))
    def polygon(s,p,fill=None,outline=None): s.d.polygon(s.ps(p),fill,outline,s.k)
    def line(s,p,fill=None,width=1):
        q=s.ps(p);w=int(width*s.k);s.d.line(q,fill,w,joint='curve')
        for x,y in(q[0],q[-1]): s.d.ellipse([x-w/2,y-w/2,x+w/2,y+w/2],fill)
    def point(s,p,fill=None):
        for x,y in p if isinstance(p[0],(tuple,list)) else [p]: s.rectangle([x,y,x,y],fill)
class Big:
    def __init__(s,i,k): s.i,s.k=i,k
    @property
    def size(s): return(s.i.width//s.k,s.i.height//s.k)
    width=property(lambda s:s.size[0]);height=property(lambda s:s.size[1])
    def paste(s,o,at=(0,0),m=None):
        if isinstance(o,Big): s.i.paste(o.i,tuple(int(v*s.k) for v in at[:2]),m.i if m else None)
        else: s.i.paste(o,tuple(int(v*s.k) for v in at[:2]),m.i)
    def convert(s,m): return s
    def point(s,f): return None
    def filter(s,f): return Big(s.i.filter(ImageFilter.MaxFilter(5)) if isinstance(f,ImageFilter.MaxFilter) else s.i.filter(f),s.k)
    def save(s,p):
        n=os.path.basename(p)[:-4]
        if n[:2]!='g_': s.i.save(G0+n+'.png');return
        fine(s,n)
class I2:
    Quantize=Image.Quantize;Dither=Image.Dither;Image=Image.Image
    @staticmethod
    def new(m,s,c=0): return Big(Image.new(m,(int(s[0]*K),int(s[1]*K)),c),K)
class D2:
    Draw=staticmethod(lambda b:SD(b))
def arr(a): return Big(Image.fromarray(a.clip(0,255).astype('uint8')),K)
def noise_tex(w,h,base,amp=.07,seed=1,cell=2):
    W,H=int(w*K),int(h*K);a=np.array(pix.rgb(base),'float32')[None,None]*(1+amp*(1.6*nz(W,H,150,seed)+1.5*nz(W,H,40,seed+1)+1.2*nz(W,H,5,seed+2))[...,None]);return arr(a)
def grass(w,h,seed=1,col='#62b552'):
    W,H=w*K,h*K;b=np.array(pix.rgb(pix.mix(col,'#2f8f4a',.12)),'float32')[None,None]
    a=b*(1+.13*nz(W,H,330,seed)+.08*nz(W,H,90,seed+1)+.05*nz(W,H,8,seed+2))[...,None];a[...,0]+=14*nz(W,H,240,seed+3)
    r=random.Random(seed);g=Image.new('L',(W,H),128);d=ImageDraw.Draw(g)
    for _ in range(W*H//150):
        x,y=r.random()*W,r.random()*H;d.line([(x,y),(x+r.uniform(-2,2),y-4-r.random()*5)],fill=r.choice([98,110,146,158]))
    # ciuffi: tre fili d'erba a ventaglio
    for _ in range(W*H//2600):
        x,y=r.random()*W,r.random()*H;c=r.choice([70,82,186])
        for q in(-1,0,1): d.line([(x+q*2,y),(x+q*5,y-8-3*(q==0))],fill=c,width=2)
    a*=(1+(np.asarray(g.filter(ImageFilter.GaussianBlur(.6))).astype('float32')-128)/128*.42)[...,None]
    im=arr(a);d=ImageDraw.Draw(im.i)
    for _ in range(w*h//9000):
        x,y=r.random()*W,r.random()*H;c=r.choice([(255,252,240),(255,222,110),(250,160,185)])
        for t in range(5): u,v=x+3.4*math.cos(t*1.257),y+3*math.sin(t*1.257);d.ellipse([u-2.2,v-2.2,u+2.2,v+2.2],fill=c)
        d.ellipse([x-1.5,y-1.5,x+1.5,y+1.5],fill=(240,170,60))
    return im
def tiles(im,box,c1,c2,tw=20,th=10,seed=2,edge='#8a7a68',shape=None):
    x0,y0,x1,y1=box;w,h=x1-x0,y1-y0;Q=2;S=K*Q;tw*=1.5;th*=1.5
    t=Image.new('RGB',(w*S,h*S),pix.shade(c1,.3));d=ImageDraw.Draw(t);r=random.Random(seed);j=0;y=0
    while y<h:
        x=-(j%2)*tw/2
        while x<w:
            c=pix.mix(c1,c2,r.random());b=[x*S,y*S,(x+tw-1)*S,(y+th-1)*S]
            d.rounded_rectangle(b,2.2*S,pix.shade(c,.16));d.rounded_rectangle([b[0],b[1],b[2]-.8*S,b[3]-1.2*S],2.2*S,pix.light(c,.45));d.rounded_rectangle([b[0]+.6*S,b[1]+.8*S,b[2]-.8*S,b[3]-1.2*S],2*S,c)
            x+=tw
        y+=th;j+=1
    t=t.resize((w*K,h*K),Image.LANCZOS);a=np.asarray(t).astype('float32')*(1+.12*nz(w*K,h*K,120,seed)+.05*nz(w*K,h*K,6,seed+1))[...,None];t=Image.fromarray(a.clip(0,255).astype('uint8'))
    m=Image.new('L',(w*S,h*S),0);md=ImageDraw.Draw(m)
    md.ellipse([0,0,w*S-1,h*S-1],fill=255) if shape=='round' else md.rounded_rectangle([0,0,w*S-1,h*S-1],(5 if edge else 0)*S,fill=255)
    m=m.resize(t.size,Image.LANCZOS);P=14
    big=Image.new('L',(t.width+2*P*K,t.height+2*P*K),0);big.paste(m,(P*K,P*K));at=((x0-P)*K,(y0-P)*K)
    if edge:
        im.i.paste((30,70,30),at,big.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(7)).point(lambda v:int(v*.5)))
        im.i.paste(pix.rgb(edge),at,big.filter(ImageFilter.MaxFilter(9)));im.i.paste(pix.light(edge,.45),at,big.filter(ImageFilter.MaxFilter(5)))
    im.i.paste(t,(x0*K,y0*K),m)
def sand(im,box,seed=3):
    x0,y0,x1,y1=box;t=noise_tex(x1-x0,y1-y0,'#f3dfa6',.09,seed);d=ImageDraw.Draw(t.i);r=random.Random(seed)
    for _ in range(t.i.width*t.i.height//5000):
        x,y=r.random()*t.i.width,r.random()*t.i.height;l=14+r.random()*30;d.arc([x,y,x+l,y+l*.35],200,340,fill=(222,196,136),width=2)
    im.paste(t,(x0,y0))
def water(im,box,shore=True,seed=5):
    x0,y0,x1,y1=box;w,h=(x1-x0)*K,(y1-y0)*K;yy=np.linspace(0,1,h)[:,None]
    a=np.array([70,176,222],'float32')*(1-yy[...,None])+np.array([30,104,190],'float32')*yy[...,None];a=np.repeat(a,w,1)*(1+.18*nz(w,h,110,seed)+.08*nz(w,h,26,seed+1))[...,None]
    t=arr(a);d=ImageDraw.Draw(t.i,'RGBA');r=random.Random(seed)
    for _ in range(w*h//3600):
        x,y=r.random()*w,r.random()*h;l=16+r.random()*46;c=r.choice([(190,236,250,150),(235,252,255,190),(20,84,170,90)]);d.arc([x,y,x+l,y+l*.3],195,345,fill=c,width=2+(l>40))
    im.paste(t,(x0,y0))
    if shore:
        d=ImageDraw.Draw(im.i,'RGBA');f=lambda x:3*math.sin(x/17)+2*math.sin(x/7.3)
        for k,q,c in((0,16,(140,214,236,120)),(0,9,(180,236,246,160)),(-1,3.5,(255,255,255,255)),(7,1.6,(255,255,255,190))):
            X=[x0+i*2 for i in range((x1-x0)//2+1)];d.polygon([(x*K,(y0+k+f(x+k*9))*K) for x in X]+[(x*K,(y0+k+q+f(x*1.02+30+k*9)*.8)*K) for x in X[::-1]],fill=c)
def fine(b,n):
    sys.path.insert(0,'/home/user/gen');from post import save
    print(n,b.i.size,flush=True);save(b.i.convert('RGB'),'map_hd/'+n+'.webp',86)
def carica(k):
    global K
    K=k;G.K=k;G.Image=I2;G.ImageDraw=D2;G.noise_tex=noise_tex;G.grass=grass;G.tiles=tiles;G.sand=sand;G.water=water;G.OUT=G0
    import gen_bg;gen_bg.ImageDraw=D2;os.makedirs(G0,exist_ok=True)
FOGLI={ # foglio: (scala, righe di oggetti, soggetto)
'verde':(3.9,[['albero','albero2','palma'],['siepe','cartello','cassa','panchina','lampione']],'round leafy trees, palm tree, flower bush, wooden sign, wooden crate, park bench, street lamp'),
'case1':(4.3,[['casa1','casa2']],'two mediterranean houses, terracotta tiled roof, blue tiled roof, windows, flower boxes'),
'case2':(4.1,[['casa4','bar']],'two mediterranean houses, purple tiled roof, bakery with green striped awning'),
'case3':(3.6,[['casa3','casa_nonna'],['casa_pesca','gelateria']],'four small mediterranean cottages, tiled roofs, ice cream shop with pink striped awning'),
'case4':(3.1,[['negozio','spogliatoio'],['hotel']],'three mediterranean houses, green tiled roof, dark blue tiled roof, purple tiled roof, windows, orange striped awning, yellow striped awning'),
'scuola':(2.5,[['scuola']],'japanese school building, clock tower, red tiled roof, windows'),
'stadio':(1.68,[['stadio']],'white soccer stadium facade, arches, purple gate, golden stars, crowd, floodlights'),
'mezzi':(3.0,[['pullman','traghetto'],['barca1','barca2','fontana']],'orange and white bus, white ferry ship, red sailboat, green sailboat, stone fountain with water'),
'faro':(3.6,[['faro','ombrellone1','ombrellone2']],'red and white striped lighthouse, red beach umbrella, blue beach umbrella'),
'interni':(3.7,[['cucina','armadietti'],['letto','tavolo','lavagna']],'kitchen counter with red pot, orange and blue lockers, bed with blue blanket, wooden table with food, green chalkboard'),
'mercato':(4.5,[['banco1','banco2'],['palloni','cassa','gatto','cono']],'market stalls with fruit and striped awning, cart of soccer balls, wooden crate, orange cat, traffic cone'),
'interni2':(4.6,[['letto','tavolo'],['gatto','cassa','foto']],'bed seen from above with blue blanket and white pillow, wooden dining table with plates of bread, red table runner, sitting orange cat, wooden crate')}
FORZA={'interni2':.62}
NO={('interni2','gatto'),('interni2','cassa'),('interni2','foto'),('interni','letto'),('interni','tavolo'),('interni','lavagna'),('mercato','gatto'),('mercato','cassa'),('verde','cassa')} # disegni usciti sbagliati
def foglio(k):
    s,righe,_=FOGLI[k];W,H=1216,832;pos=[]
    hs=[max(Image.open(G0+n+'.png').height for n in r)/6*s for r in righe];gy=(H-sum(hs))/(len(righe)+1);y=gy
    for r,h in zip(righe,hs):
        ws=[Image.open(G0+n+'.png').width/6*s for n in r];gx=(W-sum(ws))/(len(r)+1);x=gx
        if min(gx,gy)<8: print('stretto',k,gx,gy)
        for n,w in zip(r,ws):
            a=Image.open(G0+n+'.png');hh=a.height/6*s;pos.append((n,round(x),round(y+h-hh),round(w),round(hh)));x+=w+gx
        y+=h+gy
    return pos
def job(k):
    im=Image.new('RGB',(1216,832),(214,218,224))
    for n,x,y,w,h in foglio(k): m=Image.open(G0+n+'.png').resize((w,h),Image.LANCZOS);im.paste(m,(x,y),m)
    # un po' di grana e di luce dall'alto: senza, il modello lascia i colori piatti
    a=np.asarray(im).astype('float32');fg=(np.abs(a-(214,218,224)).sum(2)>12)[...,None];q=.17*nz(1216,832,9,1)+.2*nz(1216,832,46,2)+.12*nz(1216,832,3,3)
    im=Image.fromarray((a*(1+fg*q[...,None])).clip(0,255).astype('uint8'))
    return im,f"no humans, {FOGLI[k][2]}, video game asset, front view, simple background, light grey background, anime background art, detailed, painterly, weathered texture, sunlight, shadows, masterpiece, high score, great score, absurdres",FORZA.get(k,.76)
def ritaglia():
    import glob
    from post import save
    fatti={}
    for k in FOGLI:
        f=f'bgs/map_{k}.png'
        if not os.path.exists(f): continue
        im=cv2.imread(f);H,W=im.shape[:2];z=cv2.GaussianBlur(im,(3,3),0);m=np.zeros((H+2,W+2),'uint8')
        for p in[(2,2),(W-3,2),(2,H-3),(W-3,H-3)]:
            if not m[p[1]+1,p[0]+1]: cv2.floodFill(z.copy(),m,p,0,(5,)*3,(5,)*3,4|cv2.FLOODFILL_MASK_ONLY|(255<<8))
        nc,lb,st,_=cv2.connectedComponentsWithStats((m[1:-1,1:-1]==0).astype('uint8'));celle=foglio(k);sc=FOGLI[k][0];p=round(PAD*sc)
        own={} # ogni macchia va all'oggetto che copre di piu'
        for i in range(1,nc):
            if st[i,4]<40: continue
            ov=[int((lb[max(0,y):y+h,max(0,x):x+w]==i).sum()) for _,x,y,w,h in celle];own.setdefault(int(np.argmax(ov)),[]).append(i) if max(ov) else None
        big=cv2.copyMakeBorder(im,p,p,p,p,cv2.BORDER_REPLICATE);lb=cv2.copyMakeBorder(lb.astype('int32'),p,p,p,p,cv2.BORDER_CONSTANT,value=0)
        for j,(n,x,y,w,h) in enumerate(celle):
            if n in fatti or(k,n) in NO: continue
            sl=(slice(y,y+h+p),slice(x,x+w+2*p));q=np.isin(lb[sl],own.get(j,[])).astype('uint8')*255
            q=cv2.GaussianBlur(cv2.erode(q,np.ones((3,3))),(3,3),0);t=big[sl][...,::-1].astype('float32')
            if n=='albero': g=t.mean(2,keepdims=True);t=(g+(t-g)*2.1)*np.array([.86,1.06,.72]) # chioma troppo grigia
            fatti[n]=Image.fromarray(np.dstack([t.clip(0,255).astype('uint8'),q]))
    for f in glob.glob(G0+'*.png'):
        n=os.path.basename(f)[:-4]
        if n in fatti: o=fatti[n]
        else:
            v=Image.open(f);z=3 if n in('scuola','stadio') else 4;v=v.resize((v.width*z//6,v.height*z//6),Image.LANCZOS)
            o=Image.new('RGBA',(v.width+2*PAD*z,v.height+PAD*z));o.paste(v,(PAD*z,PAD*z))
        save(o,'map_hd/'+n+'.webp',90)
    print('dipinti',len(fatti))
if __name__=='__main__':
    if sys.argv[1]=='ritaglia': ritaglia()
    if sys.argv[1]=='terreni':
        carica(2);G.prop=lambda n,w,h,foot,fn,shadow=True:n
        for f in sys.argv[2:] or 'paese scuola porto isola casa spogliatoio'.split(): getattr(G,f)()
    if sys.argv[1]=='bozze':
        carica(6);Big0=fine;fine=lambda b,n:None
        G.grass=lambda w,h,*a:I2.new('RGB',(8,8));G.tiles=G.sand=G.water=lambda*a,**k:None;op=G.prop
        G.prop=lambda n,w,h,foot,fn,shadow=True:op(n,w,h,foot,fn,False)
        for f in 'paese scuola porto isola casa spogliatoio'.split(): getattr(G,f)()
        G.prop('gatto',28,24,None,G.cat);G.prop('figurina',16,19,None,G.figurina)
