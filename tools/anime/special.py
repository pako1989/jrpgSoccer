"""Illustrazioni a tutto schermo delle tecniche speciali."""
import sys,os
from pipe import *
from chars import Q
T={
"tiro_cometa":"1boy, male focus, teenage boy, spiky blue hair, red headband, blue eyes, orange soccer uniform, white shorts, shouting, kicking soccer ball, burning ball, orange fire trail, comet, foreshortening, dynamic pose, speed lines, night sky, stadium, from below",
}
NEG="multiple boys, extra ball, extra legs, chibi, emblem, brand logo, jersey number, bad hands, bad feet, extra digits, text, lowres, bad anatomy, error, worst quality, low quality, low score, signature, watermark, blurry"
if __name__=='__main__':
    p=load(False);os.makedirs('spec',exist_ok=True)
    for a in sys.argv[2:]:
        for s in sys.argv[1].split(','):
            pr=f"{T[a]}, original, safe, anime coloring, game cg, {Q}";print(a,s,len(p.tokenizer(pr).input_ids),flush=True)
            gen(p,pr,int(s),w=1216,h=704,steps=24,cfg=5.5,neg=NEG).save(f'spec/{a}_{s}.png')
