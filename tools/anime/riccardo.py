"""Riccardo e' Corvi (fal10) in divisa delle Comete: il rosso della maglia diventa arancione."""
import cv2,numpy as np,os,sys
def conv(src,dst):
    a=cv2.imread(src);h=cv2.cvtColor(a,cv2.COLOR_BGR2HSV).astype(int);H,S,V=h[...,0],h[...,1],h[...,2]
    yy=np.arange(a.shape[0])[:,None];red=((H<8)|(H>165))&(S>110)&(yy>640)
    m=cv2.GaussianBlur(cv2.morphologyEx(red.astype('uint8')*255,cv2.MORPH_CLOSE,np.ones((5,5))),(0,0),1.2)[...,None]/255.
    n=h.copy();n[...,0]=11;n[...,1]=np.clip(S*1.0,0,225);n[...,2]=np.clip(V*1.28+25,0,250)
    o=cv2.cvtColor(n.astype('uint8'),cv2.COLOR_HSV2BGR);cv2.imwrite(dst,(a*(1-m)+o*m).astype('uint8'))
if __name__=='__main__':
    conv('i2i/fal10_92_3.png','hd/riccardo.png')
    for e in('happy','determined','shout','shock','sad'):
        if os.path.exists(f'expr/fal10_{e}.png'): conv(f'expr/fal10_{e}.png',f'expr/riccardo_{e}.png')
