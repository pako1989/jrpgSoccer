"""Ritratto HD partendo dal ritratto pixel (colori, taglio e inquadratura gia' giusti)."""
import sys,os
from PIL import Image,ImageFilter
from diffusers import StableDiffusionXLImg2ImgPipeline
from pipe import *
from chars import *
R='/home/user/jrpgsoccer/assets/portraits/'
BL=float(os.environ.get("BL","26"))
def template(pid,col=0,W=768,H=960):
    im=Image.open(f'tpl/{pid}.png' if os.path.exists(f'tpl/{pid}.png') else R+pid+'.png').convert('RGBA').crop((col*112,0,col*112+112,112))
    w=700;im=im.resize((w,w),Image.BICUBIC);x=(W-w)//2;y=90
    bg=Image.new('RGB',(W,H),(206,214,226))
    b=im.crop((0,w-14,w,w-8)).resize((int(w*1.18),H-y-w+20),Image.BICUBIC)
    bg.paste(b,((W-b.width)//2,y+w-20),b);bg.paste(im,(x,y),im)
    return bg.filter(ImageFilter.GaussianBlur(BL))
def i2i(p,init,pr,seed,strength,steps=28,cfg=5,neg=NEG):
    t=time.time()
    with torch.inference_mode():
        im=p(pr,image=init,strength=strength,negative_prompt=neg,num_inference_steps=steps,guidance_scale=cfg,generator=torch.Generator().manual_seed(seed)).images[0]
    print('%.0fs'%(time.time()-t),flush=True);return im
def loadi():
    q=load(False);p=StableDiffusionXLImg2ImgPipeline(**q.components,add_watermarker=False);p.set_progress_bar_config(disable=True);return p
if __name__=='__main__':
    st=float(sys.argv[1]);seed=int(sys.argv[2]);ks=sys.argv[3:] or list(C)
    p=loadi();os.makedirs('i2i',exist_ok=True)
    for k in ks:
        print(k,len(p.tokenizer(prompt(k)).input_ids),flush=True)
        i2i(p,template(k),prompt(k),seed,st).save(f'i2i/{k}_{int(st*100)}_{seed}.png')
