"""Sfondi: stessa composizione di quelli in pixel art, ridisegnati come fondali di un anime."""
from PIL import Image,ImageFilter
from chars import Q
R='/home/user/jrpgsoccer/assets/bg/'
SC={'school':'japanese high school building, clock tower, soccer field, soccer goal, trees, grass',
'town':'mediterranean seaside town, colorful houses, terracotta roofs, sea, lighthouse on hill, trees, stone pavement',
'island':'tropical island, white round stadium, floodlights, palm trees, sandy beach, ocean',
'stadium':'soccer stadium, packed stands, huge crowd, stadium lights, soccer field, center circle, green grass',
'locker':'locker room, orange lockers and blue lockers, wooden bench, soccer ball, tiled floor, indoors, ceiling light'}
TM={'day':'day, blue sky, fluffy cumulonimbus clouds, sunlight','sunset':'sunset, orange sky, purple clouds, evening, warm light, glowing windows','night':'night, starry sky, dark blue, city lights'}
NEG="1girl, 1boy, close-up, pixel art, text, watermark, signature, logo, lowres, jpeg artifacts, worst quality, low quality, low score, bad score, blurry, bad perspective, flat color"
ST={'stadium':.85}
def job(k):
    if k[:4]=='map_':
        import importlib,mappa;importlib.reload(mappa);return mappa.job(k[4:])
    s,_,t=k.partition('_');n='comet, '+TM['night'] if k=='island_night' else 'crescent moon, '+TM['night'] if k=='town_night' else TM.get(t,'')
    im=Image.open(R+k+'.png').convert('RGB').resize((1344,608),Image.LANCZOS).filter(ImageFilter.GaussianBlur(1))
    return im,f"no humans, scenery, {SC[s]}, {n}, wide shot, anime background, detailed, painterly, {Q}",ST.get(s,.8)
