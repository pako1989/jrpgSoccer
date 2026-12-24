Q="masterpiece, high score, absurdres"
S="original, safe, solo, portrait, upper body, looking at viewer, anime coloring, game cg, bright"
B="light grey background"
TEAM="soccer uniform, orange sportswear, white v-neck"
C={
"leo":("1boy, male focus, teenage boy","fair skin, short spiky blue hair, blue eyes, red headband, smile",TEAM),
"nico":("1boy, male focus, teenage boy","pale skin, short wavy blonde hair, light blue eyes, grin",TEAM),
"mira":("1girl, teenage girl","tan, long silver hair, single braid over shoulder, violet eyes, light smile",TEAM),
"bruno":("1boy, male focus, teenage boy","tan, brown buzz cut, thick eyebrows, brown eyes, serious",TEAM),
"dario":("1boy, male focus, teenage boy","fair skin, long black hair, high ponytail, green eyes, calm","soccer uniform, green sportswear, white v-neck"),
"fal10":("1boy, male focus, teenage boy","pale skin, spiky black hair, red eyes, smirk, sharp eyes","soccer uniform, black sportswear, red v-neck"),
"nonna":("1girl, old woman, wrinkled skin","grey hair, hair bun, round eyewear, brown eyes, gentle smile","purple cardigan, shawl"),
"mister":("1boy, male focus, old man, wrinkled skin","grey hair, grey mustache, red baseball cap, brown eyes, laughing, open mouth","blue track jacket, whistle around neck"),
}
NEG="adidas, nike, brand logo, three stripes, backlighting, glowing eyes, dark, chibi, child, emblem, jersey number, collared shirt, necktie, school uniform, sweater, multiple views, hands, horns, text, lowres, bad anatomy, error, cropped head, worst quality, low quality, low score, signature, watermark, blurry"
def prompt(k,expr=None):
    a,b,c=C[k]
    return f"{a}, {S}, {expr+', ' if expr else ''}{b}, {c}, {B}, {Q}"
