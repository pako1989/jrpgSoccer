"""Toglie dall'APK gli sprite in pixel art dei personaggi che hanno gia' la versione disegnata.
Aggiorna exclude_filter in export_presets.cfg e i parametri d'importazione; lo lancia tools/export_apk.sh."""
import glob, json, os, re
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')


def ids(pat, end):
    return {os.path.basename(f)[:-len(end)] for f in glob.glob(f'{R}/assets/{pat}*{end}')}


out = ['tests/*', 'tools/*']
for old, new in (('action', ids('heads/', '_normal.webp')), ('field', ids('field_hd/', '.webp')), ('portraits', ids('portraits_hd/', '_normal.webp'))):
    out += [f'assets/{old}/{i}.png' for i in sorted(ids(old + '/', '.png') & new)]
p = R + '/export_presets.cfg'
s = open(p).read()
s = re.sub(r'exclude_filter="[^"]*"', 'exclude_filter="%s"' % ', '.join(out), s)
open(p, 'w').write(s)
print(len(out) - 2, 'sprite vecchi esclusi')

# Sprite piccoli: chi si vede solo in campo (scala 1, celle da 144 px) puo' essere piu' leggero di chi cammina sulla mappa.
teams = json.load(open(R + '/data/teams.json'))
art = {q['id']: q['art'] for q in teams['cometa']['bench'] if 'art' in q}
walk = {x['id'] for x in json.load(open(R + '/data/world.json'))['people']}
walk |= {st.get('who') for ch in json.load(open(R + '/data/story.json'))['chapters'] for st in ch['steps'] + [ch['match']]}
walk = {art.get(i, i) for i in walk} | {'leo'}


def param(f, kw):
    t = old = open(f).read()
    for k, v in kw.items():
        t = re.sub(r'(?m)^(%s)=.*' % re.escape(k), r'\g<1>=%s' % v, t)
    if t != old:
        open(f, 'w').write(t)
    return t != old


n = 0
for f in glob.glob(R + '/assets/field_hd/*.webp.import'):
    n += param(f, {'compress/mode': 1, 'compress/lossy_quality': 0.45, 'process/size_limit': 0 if os.path.basename(f).split('.')[0] in walk else 1152})
for d in ('portraits_hd', 'heads'):
    for f in glob.glob(f'{R}/assets/{d}/*.webp.import'):
        n += param(f, {'compress/lossy_quality': 0.65})
print(n, 'immagini da reimportare')
