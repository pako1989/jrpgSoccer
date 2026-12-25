"""Illustrazioni a tutto schermo delle tecniche speciali: azione + aspetto del personaggio."""
from chars import Q
NEG="from behind, from below, ass focus, crotch, extra ball, extra arms, extra legs, chibi, emblem, brand logo, jersey number, bad hands, bad feet, text, lowres, bad anatomy, error, worst quality, low quality, low score, signature, watermark, blurry"
KICK="shouting, full body, from side, midair, kicking one soccer ball"
LOOK={
"old10":"1boy, teenage boy, spiky dark blue hair, white headband, blue eyes, beige soccer uniform, brown trim",
"arbitro":"1boy, adult man, short black hair, plain yellow referee shirt, black shorts, black wristwatch",
"leo":"1boy, teenage boy, spiky blue hair, red headband, blue eyes, orange soccer uniform, white shorts",
"nico":"1boy, teenage boy, wavy blonde hair, light blue eyes, orange soccer uniform, white shorts",
"mira":"1girl, teenage girl, tan, long silver hair, single braid, violet eyes, orange soccer uniform, white shorts",
"dario":"1boy, teenage boy, long black hair, ponytail, green eyes, green soccer uniform, goalkeeper gloves",
"bruno":"1boy, teenage boy, tan, brown buzz cut, thick eyebrows, brown eyes, orange soccer uniform",
"fal10":"1boy, teenage boy, pale skin, messy black hair, red eyes, black soccer uniform, red trim",
"tig10":"1boy, teenage boy, tan, wild blonde hair, scar on cheek, yellow soccer uniform, black shorts",
}
T={
"arbitro":("arbitro","serious, upper body, blowing whistle, whistle in mouth, pointing at viewer, raised arm, soccer stadium, dramatic light"),
"tiro_cometa":("leo",KICK+", burning ball, orange fire trail, comet, night sky, stadium"),
"prima_cometa":("old10",KICK+", white golden comet trail, starry night sky, seaside dirt field, sepia light"),
"supernova":("leo",KICK+", glowing golden ball, supernova explosion, light rays, galaxy, starry sky"),
"fulmine_dorato":("nico",KICK+", golden lightning, electricity, sparks, dark clouds, stadium"),
"rovesciata_sole":("nico","short hair, shouting, full body, from side, midair, leaning back, high kick, leg up, kicking one soccer ball, huge sun, sunset, orange sky, sun rays, stadium"),
"passo_fantasma":("mira","light smile, full body, from side, running, dribbling one soccer ball, purple mist, afterimage, moonlight, night, stadium"),
"danza_luna":("mira","smile, spinning, dancing, one soccer ball, floating hair, full moon, white light particles, night sky"),
"mani_ferro":("dario","shouting, upper body, reaching towards viewer, catching one soccer ball, both hands, green aura, shockwave"),
"volo_aquila":("dario","shouting, full body, flying sideways, outstretched arm, one soccer ball, giant eagle spirit, green wind"),
"muro_roccia":("bruno","shouting, arms crossed, standing firm, giant rock wall behind, debris, dust, orange aura"),
"artiglio_falco":("fal10","evil smile, full body, from side, midair, kicking one soccer ball, red claw marks, black falcon, red energy, night"),
"picchiata_nera":("fal10",KICK+", dark purple energy, black feathers, giant black falcon, red moon, night"),
"ala_nera":("fal10","smirk, running, dribbling one soccer ball, black wings, black feathers, purple energy, night, stadium"),
"zanna_tigre":("tig10",KICK+", giant tiger spirit, roaring tiger, golden energy, stadium"),
}
LUOGHI={ # sfondi senza un disegno di partenza
"shop":"interior of a small cozy sports shop, wooden shelves, soccer cleats on shelves, soccer balls, hanging colorful plain shirts, wooden counter, large window, seaside town outside, warm afternoon sunlight, wooden floor",
"centro":"modern soccer training center on green hills, glass building, large windows, green soccer pitches, white goals, trees, blue sky, clouds, bright daylight",
}
def neg(k): return "1girl, 1boy, person, mannequin, text, sign, logo, brand logo, watermark, signature, lowres, worst quality, low quality, low score, blurry, bad perspective, pixel art, flat color" if k in LUOGHI else NEG
def prompt(k):
    if k in LUOGHI: return f"no humans, scenery, {LUOGHI[k]}, wide shot, anime background, detailed, painterly, {Q}"
    who,act=T[k]
    return f"{LOOK[who]}, {act}, original, safe, anime coloring, game cg, {Q}"
