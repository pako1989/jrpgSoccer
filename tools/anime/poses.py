"""Corpi anime per le pose d'azione: un disegno per posa in divisa neutra (maglia verde, calzoncini blu, calze rosse),
poi ricolorato per squadra e pelle; la testa viene dal ritratto."""
import sys
sys.path.insert(0,'/home/user/jrpgsoccer/tools')
import pix
pix.SS=6
import gen_action as G
from pix import *
from PIL import Image,ImageFilter
from chars import Q
DESC={'run0':'running','run1':'running','run2':'running','run3':'running','kick0':'swinging leg back, about to kick','kick1':'leg swung far back, about to kick','kick2':'kicking','kick3':'high kick, leg up','over0':'bicycle kick, upside-down, midair','over1':'bicycle kick, upside-down, midair','head0':'jumping, arched back, midair','head1':'jumping, leaning forward, midair','slide':'slide tackle, sliding on ground','stop':'braking, legs apart','block':'jumping, one leg raised, arms up','fall':'falling, off balance','ready':'crouching slightly, ready stance','dive0':'diving, jumping sideways, outstretched arms','dive1':'flying, horizontal, diving, outstretched arms','catch':'crouching, arms forward','win':'jumping, arms up, fist pump','aura':'standing, clenched hands, power stance'}
TEAM={'gk':'#22b14c','shirt':'#22b14c','trim':'#ffffff','shorts':'#2a50e0','socks':'#e02020'}
def ref(n,gk=False):
    p={'look':[0,'bald','#caa07a','#553322',''],'role':'GK' if gk else 'FW','num':''}
    # niente capelli: la testa vera arriva dal ritratto
    c={}
    def grab(self,colors=0): c['i']=self.img;return self.img
    o=pix.Canvas.out;pix.Canvas.out=grab
    of=G.head;import head as H;fh=H.front_hair;bh=H.back_hair;H.front_hair=lambda*a:None;H.back_hair=lambda*a:None
    op=pix.Canvas.push
    def push(self,x=0,y=0,rot=0,sx=1,sy=None): op(self,x,y+(4 if sx==.56 else 0),rot,.42 if sx==.56 else sx,sy)
    pix.Canvas.push=push
    try: G.figure(p,TEAM,G.POSES[n])
    finally: pix.Canvas.out=o;pix.Canvas.push=op;H.front_hair=fh;H.back_hair=bh
    im=c['i'];bg=Image.new('RGB',im.size,(214,218,224));bg.paste(im,(0,0),im);return bg.resize((880,840),Image.LANCZOS)
def job(n):
    gk=n.startswith('gk_');k=n[3:] if gk else n
    pr=f"1boy, male focus, bald, solo, slim, tall, full body, from side, profile, {DESC[k]}, dynamic pose, soccer uniform, green shirt, short sleeves, blue shorts, red socks, black shoes, original, safe, anime coloring, game cg, simple background, light grey background, {Q}"
    if gk: pr=pr.replace('short sleeves','long sleeves, white gloves')
    return ref(k,gk).filter(ImageFilter.GaussianBlur(1)),pr,.74
NEG="hair, pixel art, motion lines, motion blur, debris, hat, ball, emblem, text, logo, jersey number, chibi, extra arms, extra legs, missing limb, bad anatomy, bad hands, bad feet, multiple views, lowres, worst quality, low quality, low score, signature, watermark, blurry, shadow"
if __name__=='__main__':
    A=Image.new('RGB',(1056*2,1008*2))
    for i,n in enumerate(['run0','kick3','slide','dive1']): A.paste(ref(n),(i%2*1056,i//2*1008))
    A.resize((880,840)).save('/tmp/a.png')
