"""Ritaglia il personaggio dallo sfondo con il modello isnet-anime."""
import numpy as np, cv2, onnxruntime as ort, sys
from PIL import Image
_s=None
def matte(im,s=1024):
    global _s
    if _s is None:
        o=ort.SessionOptions();o.intra_op_num_threads=2
        _s=ort.InferenceSession('/home/user/models/seg/isnetis.onnx',o,providers=['CPUExecutionProvider'])
    a=np.asarray(im.convert('RGB')).astype('float32')/255;h,w=a.shape[:2]
    k=s/max(h,w);nh,nw=int(h*k),int(w*k);pad=np.zeros((s,s,3),'float32');y,x=(s-nh)//2,(s-nw)//2
    pad[y:y+nh,x:x+nw]=cv2.resize(a,(nw,nh))
    m=_s.run(None,{_s.get_inputs()[0].name:pad.transpose(2,0,1)[None]})[0][0,0]
    return cv2.resize(m[y:y+nh,x:x+nw],(w,h)).clip(0,1)
def cutout(im):
    """Alfa netto e bordi ripuliti dal bianco dello sfondo."""
    m=matte(im);m=((m-.25)/.6).clip(0,1)
    # via i segni staccati dal personaggio (pennellate e foglie dello sfondo)
    _,lb,st,_c=cv2.connectedComponentsWithStats((m>.05).astype('uint8'));m=m*(lb==1+int(np.argmax(st[1:,4])))
    a=np.asarray(im.convert('RGB')).astype('float32')
    solid=(m>.97).astype('uint8');solid=cv2.erode(solid,np.ones((3,3)))
    # il colore dei pixel di bordo viene preso dall'interno piu' vicino
    _,lab=cv2.distanceTransformWithLabels(1-solid,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
    ys,xs=np.nonzero(solid);lut=np.zeros((lab.max()+1,2),int);lut[lab[ys,xs]]=np.stack([ys,xs],1)
    src=a[lut[lab][...,0],lut[lab][...,1]];t=m[...,None]
    white=(a.min(2,keepdims=True)>200)
    c=np.where((t<.97)&white,src,a)
    return Image.fromarray(np.dstack([c,m*255]).astype('uint8'),'RGBA')
