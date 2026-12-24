"""Dai disegni delle pose ricava corpo in grigio + maschera dei colori (r=maglia g=calzoncini b=calze, bianco=pelle).
Scrive assets/bodies/<posa>.webp (sinistra: corpo, destra: maschera) e data/bodies.json con la posizione della testa."""
import sys,os,json,cv2,numpy as np
sys.path.insert(0,'/home/user/jrpgsoccer/tools')
import gen_action as G
from PIL import Image
from cut import matte
W,H=880,840;K=W/176
def bones(n):
    p=G.POSES[n];d=G.dirv;add=G.add;r=np.radians(p['rot']);c,s=np.cos(r),np.sin(r)
    M=lambda q:np.array([(q[0]*c-q[1]*s+p['x'])*K,(q[0]*s+q[1]*c+p['y'])*K])
    hip=(0,0);tr=p['tr'];o={'hip':M(hip),'chest':M(add(hip,d(180-tr,31))),'neck':M(add(hip,d(180-tr,40)))}
    hp=add(add(hip,d(180-tr,40)),d(180-tr,13));o['head']=M((hp[0]+2,hp[1]+2));o['rot']=p['rot']+tr*.35+p['hd']
    o['shoe']=[]
    for a,f,b in((p['lF'],p['fF'],0),(p['lB'],p['fB'],1)):
        h=(-3 if b else 3,-1);k=add(h,d(a[0],28));an=add(k,d(a[1],27));o['shoe'].append((M(add(an,d(f,-4))),M(add(an,d(f,13)))))
    return o
def seg(P,a,b):
    v=b-a;t=np.clip(((P-a)@v)/(v@v),0,1)[...,None];return np.linalg.norm(P-a-t*v,axis=-1)
def work(n):
    k=n[3:] if n[:3]=='gk_' else n
    im=Image.open(f'pose/{n}.png').convert('RGB').resize((W,H),Image.LANCZOS);B=bones(k)
    al=np.clip((matte(im)-.3)/.5,0,1);a=np.asarray(im).astype('float32');hsv=cv2.cvtColor(np.asarray(im),cv2.COLOR_RGB2HSV).astype(int);h,s,v=hsv[...,0],hsv[...,1],hsv[...,2]
    nc,lb,sts,_=cv2.connectedComponentsWithStats((al>.4).astype('uint8'));big=1+int(np.argmax(sts[1:,4]));al*=cv2.dilate((lb==big).astype('uint8'),np.ones((5,5)))
    yy,xx=np.mgrid[:H,:W];P=np.stack([xx,yy],-1).astype('float32')
    shoe=np.minimum(*[seg(P,*q) for q in B['shoe']])<7.5*K
    red=((h<6)|(h>168))&(s>105);skin=(h<=22)&(s>22)&(s<=135)&(v>70)&~red;green=(h>=33)&(h<=93)&(s>50);blue=(h>93)&(h<=135)&(s>60)
    shoe&=~red&~skin
    up=(seg(P,B['neck'],B['chest'])<19*K)&(np.linalg.norm(P-B['hip'],axis=-1)>15*K);green|=blue&up;blue&=~up
    cls=[green&~shoe,blue&~shoe,red,skin&~shoe]
    lum=a.max(-1);out=np.repeat(np.where(shoe,lum*.95,a.mean(-1))[...,None],3,-1);out[~(shoe|cls[0]|cls[1]|cls[2]|cls[3])]=a[~(shoe|cls[0]|cls[1]|cls[2]|cls[3])]*.9
    m=np.zeros((4,H,W),'float32')
    for i,c in enumerate(cls):
        c=c&(al>.5)
        if c.sum()<50: continue
        ref=np.percentile(lum[c],80) if i<3 else None
        w=cv2.GaussianBlur(c.astype('float32'),(0,0),.8);m[i]=w
        if i<3:
            g=np.clip(lum/ref,.0,1.12);g=np.clip(g,0,1.12)/1.12;out[c]=np.repeat(g[c][:,None],3,1)*255
        else: out[c]=a[c]/np.percentile(a[c],80,axis=0)*np.array([255,255,255.])*.97
    # testa calva da togliere: cerchio attorno al centro della testa, la copre quella vera
    hd=np.linalg.norm(P-B['head'],axis=-1)<15.5*K
    neck=seg(P,B['neck']*1.0,B['chest'])<7*K
    al=np.where(hd&~neck&~cls[0],0,al)
    rgb=np.stack([np.maximum(m[0],m[3]),np.maximum(m[1],m[3]),np.maximum(m[2],m[3])],-1)*255
    # espande i colori oltre il bordo per non avere aloni
    solid=(al>.95).astype('uint8');_,lab=cv2.distanceTransformWithLabels(1-solid,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL);ys,xs=np.nonzero(solid);L=np.zeros((lab.max()+1,2),int);L[lab[ys,xs]]=np.stack([ys,xs],1);q=L[lab]
    out=np.where(al[...,None]<.95,out[q[...,0],q[...,1]],out);rgb=np.where(al[...,None]<.95,rgb[q[...,0],q[...,1]],rgb)
    body=np.dstack([out.clip(0,255),al*255]).astype('uint8');mask=np.dstack([rgb,np.full((H,W),255)]).astype('uint8')
    return Image.fromarray(np.hstack([body,mask]),'RGBA'),dict(head=[float(B['head'][0]/W),float(B['head'][1]/H)],rot=float(B['rot']))
def color(img,shirt,shorts,socks,skin):
    a=np.asarray(img).astype('float32')/255;b,m=a[:,:W],a[:,W:,:3];sk=m.min(-1,keepdims=True);r=m-sk
    c=b[...,:3]
    for i,k in enumerate((shirt,shorts,socks)): 
        t=np.array(G.rgb(k))/255.;c=c*(1-r[...,i:i+1]*(1-t))*(1+.12*r[...,i:i+1])
    c=c*(1-sk*(1-np.array(G.rgb(skin))/255.))
    return Image.fromarray((np.dstack([c.clip(0,1),b[...,3]])*255).astype('uint8'),'RGBA')
if __name__=='__main__':
    R='/home/user/jrpgsoccer/tools/head.py'
    A=Image.new('RGBA',(W*2,H),(90,150,90,255))
    for i,n in enumerate(sys.argv[1:]):
        im,d=work(n);c=color(im,'#f07a20','#1d2f6b','#f07a20','#eebb92');A.paste(c,(i*W,0),c)
    A.save('/tmp/a.png')
