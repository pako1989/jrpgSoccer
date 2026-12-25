"""Descrizioni automatiche di tutti i personaggi, ricavate da data/teams.json."""
import json,re,os,colorsys
from chars import C,Q,S,NEG
R='/home/user/jrpgsoccer/'
D=json.load(open(R+'data/teams.json'));D.pop('_comment',None);TE=json.load(open(R+'data/techniques.json'));TE.pop('_comment',None)
P={};TEAM_OF={}
for k,t in D.items():
    for p in t['players']+t.get('bench',[]):
        if 'art' in p: continue   # convocato in nazionale: usa i disegni della vecchia squadra
        P[p['id']]=p;TEAM_OF[p['id']]=k
if 'gino' not in P: P['gino']={'id':'gino','name':'Gino Bassi','short':'Gino','look':[1,'swept','#8a8f9c','#4a3020','brows'],'coat':'#3f8a4f'};TEAM_OF['gino']='_npc'
CAPITANI='cor10 kam10 alb9 aur10'.split();CONVOCATI='molo10 tig10 lag10 vol7 fal3'.split()
GIRLS=set('old4 old6 old8 cor2 cor5 cor7 cor9 kam3 kam5 kam7 kam9 kam10 alb5 alb7 alb10 aur2 aur4 aur7 aur9 aur10 gemma sveva delia molo7 tig7 lag2 lag5 lag8 lag10 vol1 vol4 vol7 fal4 fal7 tor2 tor6 tor9 tor10 lup3 lup6 lup8 lup11 dra3 dra5 dra8 dra11 gia2 gia5 gia7 ecl2 ecl4 ecl7 ecl9 ecl10'.split())
def cname(h,hair=False):
    r,g,b=(int(h[i:i+2],16)/255 for i in(1,3,5));H,s,v=colorsys.rgb_to_hsv(r,g,b);H*=360
    if v<.24 or(v<.3 and s<.35): return 'black'
    if s<.2: return ('white' if v>.88 else 'silver' if v>.75 else 'grey') if v>.42 else 'dark grey'
    if H<18 or H>=340:
        if v<.5 and 8<H<30: return 'dark brown'
        return 'pink' if s<.5 and v>.8 else 'red' if v>.55 else 'dark red'
    if H<48:
        if v<.6: return 'dark brown' if v<.36 else 'brown'
        if hair and s<.72 and H>=30: return 'light brown' if v<.82 else 'blonde'
        return 'orange' if H<34 else ('blonde' if hair else 'yellow')
    if H<70: return 'blonde' if hair else 'yellow' if H<62 else 'lime green'
    if H<100: return 'lime green' if v>.6 else 'green'
    if H<168: return 'green' if v>.35 else 'dark green'
    if H<198: return 'teal' if s>.35 or v<.7 else 'light blue'
    if H<248: return 'light blue' if s<.5 and v>.8 else 'blue' if v>.45 else 'dark blue'
    if H<300: return 'purple' if v>.35 else 'dark purple'
    return 'pink' if v>.8 else 'magenta'
HAIR={'bun':'long hair, hair bun','bald':'bald, shaved head','ponytail':'long hair, high ponytail','bowl':'bowl cut, short hair','buzz':'buzz cut, very short hair','bob':'bob cut','short':'short hair','curly':'curly hair, short hair','braid':'long hair, single braid over shoulder','swept':'short hair, swept back hair','spiky':'spiky hair, short hair','wavy':'wavy hair, medium hair','mohawk':'mohawk, undercut','long':'long hair, straight hair','wild':'wild messy hair, medium hair','rival':'messy hair, medium hair','twinA':'spiky hair, sidelocks','twinB':'spiky hair, hair over one eye'}
SK=['fair skin','light tan skin','tan','dark-skinned']
EX={'':'','freckles':'freckles','brows':'thick eyebrows','glasses':'glasses','band':'headband','scar':'scar on cheek'}
MOOD=['smile','serious','grin','smirk','calm','confident smile']
KIT={'sogno':'beige sportswear, brown v-neck, 1970s \\(style\\)','corallo':'coral red sportswear, white v-neck','kamari':'gold sportswear, green v-neck','albione':'white sportswear, dark blue v-neck','auravia':'white sportswear, cyan v-neck','molo':'light blue sportswear, white v-neck','tigri':'yellow sportswear, black v-neck','lago':'purple sportswear, light blue v-neck','volpi':'red sportswear, white v-neck','falco':'black sportswear, red v-neck','cometa':'orange sportswear, white v-neck','tori':'magenta sportswear, yellow v-neck','lupi':'white sportswear, blue v-neck','draghi':'dark green sportswear, yellow v-neck','giaguari':'lime green sportswear, dark green v-neck','eclissi':'dark purple sportswear, gold v-neck'}
M="1boy, male focus, "
NPC={
"preside":(M+"old man, wrinkled skin","bald, grey sideburns, glasses, blue eyes, stern","dark grey suit, necktie"),
"remo":(M+"old man, wrinkled skin","tan, bald, white beard, thick eyebrows, blue eyes, gentle smile","blue raincoat, fisherman"),
"zoe":("1girl, cheerful girl","orange hair, bob cut, green eyes, freckles, grin","yellow t-shirt"),
"oreste":(M+"mature man, plump","swept back white hair, thick eyebrows, brown eyes, smile","pink striped apron, white shirt"),
"ines":("1girl, adult woman, journalist","tan, dark brown hair, ponytail, brown eyes, glasses, smile","teal jacket, white shirt"),
"marea":("1girl, mature woman, ship captain","tan, wavy grey hair, medium hair, blue eyes, confident smile","navy blue captain coat, white peaked cap"),
"faro":(M+"old man, wrinkled skin","wild grey hair, grey beard, thick eyebrows, blue eyes, calm","dark red knit sweater"),
"stella":("1girl, adult woman, elegant","dark purple hair, hair bun, violet eyes, smile","purple blazer, white blouse"),
"vesper":(M+"old man, wrinkled skin, elegant","fair skin, long white hair, sharp amber eyes, thick eyebrows, stern","dark purple coat, high collar"),
"gino":(M+"old man, 60 years old, plump, stout","short grey hair, receding hairline, bushy grey mustache, thick eyebrows, brown eyes, sly smile","green plaid shirt, collared shirt, brown apron, shopkeeper"),
"old10":(M+"teenage boy","light tan skin, spiky dark blue hair, white headband, blue eyes, confident grin","plain soccer jersey, beige sportswear, brown v-neck"),
"old8":("1girl, teenage girl","fair skin, long brown hair, single braid over shoulder, blue eyes, gentle smile","plain soccer jersey, beige sportswear, brown v-neck"),
"old1":(M+"teenage boy, elegant","pale skin, messy dark purple hair, medium hair, sharp amber eyes, serious","plain soccer jersey, olive green sportswear, long sleeves"),
"old11":(M+"teenage boy","fair skin, swept back black hair, red eyes, scar on cheek, smirk","plain soccer jersey, beige sportswear, brown v-neck"),
"cor10":(M+"teenage boy, polynesian","tan, long wavy black hair, hair tied back, teal eyes, open smile, cheerful","plain soccer jersey, coral red sportswear, white v-neck"),
"kam10":("1girl, teenage girl","dark skin, dark-skinned female, black hair, box braids, short braids, gold hair beads, amber eyes, smile","plain soccer jersey, gold sportswear, green v-neck"),
"alb9":(M+"teenage boy, tall","fair skin, short red hair, freckles, green eyes, honest smile","plain soccer jersey, white sportswear, dark blue v-neck"),
"aur10":("1girl, teenage girl","pale skin, straight silver blue hair, bob cut, grey eyes, gentle smile, bright","plain soccer jersey, white sportswear, cyan v-neck"),
"pia":("1girl, cheerful girl","dark-skinned, black hair, curly hair, brown eyes, big smile","light blue t-shirt"),
}
def desc(k):
    if k in C: return C[k]
    if k in NPC: return NPC[k]
    p=P[k];sk,st,hc,ec,ex=p['look'];t=TEAM_OF[k];i=int(re.sub(r'\D','','0'+k) or 0)+len(k)*(ord(k[0])%5)
    ey=cname(ec);ey={'black':'dark brown','orange':'amber','yellow':'yellow','dark brown':'brown','dark grey':'grey','teal':'aqua','dark red':'red','dark green':'green','dark blue':'blue'}.get(ey,ey)
    hair=HAIR[st] if st=='bald' else cname(hc,True)+' '+HAIR[st];k2=KIT[t]
    if p['role']=='GK': k2=cname(D[t]['gk'])+' sportswear, long sleeves'
    b=', '.join(x for x in ('dark skin, dark-skinned '+('female' if k in GIRLS else 'male') if sk==3 else SK[sk],hair,ey+' eyes',EX[ex],{'gia10':'big smile','ecl10':'calm','dra7':'gentle smile','tor10':'confident smile','elia':'smile'}.get(k,MOOD[i%6])) if x)
    return ("1girl, teenage girl" if k in GIRLS else M+"teenage boy"),b,"plain soccer jersey, "+k2
def prompt(k):
    a,b,c=desc(k);return f"{a}, {S}, {b}, {c}, light grey background, {Q}"
def neg(k):
    n=NEG
    if k in('zoe','pia'): n=n.replace('chibi, child, ','chibi, ')
    if k in('preside','ines','stella','gino'): n=n.replace('collared shirt, necktie, school uniform, ','')
    return n
def exprs():
    """Espressioni usate davvero nei dialoghi, piu' il grido per chi ha una tecnica."""
    from collections import defaultdict
    e=defaultdict(set)
    for f in('story','world','map'):
        for a,b in re.findall(r'"([a-z0-9]+)\|(normal|happy|determined|shout|shock|sad)\|',open(R+f'data/{f}.json').read()):
            e[a].add(b)
    for t in TE.values():
        for w in t['who']: e[w].add('shout')
        if t.get('duo'): e[t['duo']].add('determined')
    e['gino']|={'happy'}
    for k in CAPITANI: e[k]|={'determined','happy'}
    for k in CONVOCATI: e[k]|={'happy','sad','shock','determined'}
    return e
if __name__=='__main__':
    for k in P: print(k,'|',prompt(k).replace(S,'~'))
