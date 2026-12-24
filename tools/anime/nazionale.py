"""Sprite piccoli con la divisa della nazionale: assets/field_hd/naz_<id>.webp per le Comete e i convocati."""
import os
import auto
from piccoli import foglio
H=auto.R+'assets/field_hd/'
def save(im,n):
    im.save(H+n,'WEBP',quality=92,method=6)
    if not os.path.exists(H+n+'.import'):    # stessi parametri d'importazione degli altri sprite; il resto lo aggiunge Godot
        par=open(H+'leo.webp.import').read().split('[params]')[1]
        open(H+n+'.import','w').write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://assets/field_hd/%s"\n\n[params]'%n+par)
C=auto.D['cometa'];kit=C|C['nazionale']
for p in C['players']+C['bench']:
    f=p.get('art',p['id']);k=(auto.P[f],auto.TEAM_OF[f])
    auto.P[f]=p;auto.TEAM_OF[f]='naz';auto.D['naz']=kit
    save(foglio(f),f"naz_{p['id']}.webp")
    auto.P[f],auto.TEAM_OF[f]=k
