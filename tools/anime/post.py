"""Ritaglio, inquadratura quadrata e salvataggio dei ritratti nel gioco."""
import sys,os
from PIL import Image
from cut import cutout
from expr import face
OUT='/home/user/jrpgsoccer/assets/portraits_hd/'
IMP='''[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/%s"

[params]

compress/mode=1
compress/lossy_quality=0.9
mipmaps/generate=true
process/fix_alpha_border=true
detect_3d/compress_to=0
'''
def save(im,rel,q=95):
    f='/home/user/jrpgsoccer/assets/'+rel;os.makedirs(os.path.dirname(f),exist_ok=True);im.save(f+'.tmp','WEBP',quality=q,method=6);os.replace(f+'.tmp',f)
    if not os.path.exists(f+'.import'): open(f+'.import','w').write((IMP%rel).replace('lossy_quality=0.9','lossy_quality=0.6') if 'field_hd' in rel else (IMP%rel).replace('lossy_quality=0.9','lossy_quality=0.75') if rel.startswith(('portraits_hd','heads')) else IMP%rel)
def box(base,frac=.44):
    """Quadrato con il viso sempre della stessa misura e alla stessa altezza."""
    x,y,w,h=face(base);s=int(min(base.width,max(w/frac,680)));cx=x+w/2;cy=y+h/2
    x0=int(min(max(0,cx-s/2),base.width-s));y0=int(min(max(0,cy-s*.56),base.height-s));print('viso',(x,y,w,h),'riquadro',(x0,y0,s));return x0,y0,x0+s,y0+s
if __name__=='__main__':
    for a in sys.argv[1:]:
        k,src=a.split('=');base=Image.open(src);b=box(base)
        for e in ['normal','happy','determined','shout','shock','sad']:
            f=src if e=='normal' else f'expr/{k}_{e}.png'
            if os.path.exists(f): save(cutout(Image.open(f).convert('RGB')).crop(b).resize((640,640),Image.LANCZOS),f'portraits_hd/{k}_{e}.webp')
