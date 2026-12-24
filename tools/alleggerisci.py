"""Toglie dall'APK gli sprite in pixel art dei personaggi che hanno gia' la versione disegnata.
Aggiorna exclude_filter in export_presets.cfg; lo lancia tools/export_apk.sh."""
import glob, os, re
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
