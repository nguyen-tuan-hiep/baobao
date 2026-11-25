"""Builds the hanzi font: LXGW WenKai GB (SIL OFL) cut down to the characters the app's data uses.
The web package ships it as ~200 woff2 slices; this merges the slices that hold our characters.
Usage: python tools/build-font.py [path/to/learn-chinese]   (needs: pip install fonttools brotli)"""
import json, sys, glob, os
from fontTools.ttLib import TTFont
from fontTools.merge import Merger
from fontTools import subset

here = os.path.dirname(os.path.abspath(__file__))
web = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, '../../learn-chinese')
data = os.path.join(here, '../Baobao/Resources/Data')
out = os.path.join(here, '../Baobao/Resources/Fonts/LXGWWenKaiGB-Baobao.ttf')

text = ''.join(open(p, encoding='utf-8').read() for p in glob.glob(os.path.join(data, '*.json')))
text += open(os.path.join(here, 'extra-chars.txt'), encoding='utf-8').read() if os.path.exists(os.path.join(here, 'extra-chars.txt')) else ''
wanted = {ord(c) for c in text if 0x2E80 <= ord(c) <= 0xFFEF}  # CJK and fullwidth punctuation; Latin and emoji come from the system

slices, covered = [], set()
for p in sorted(glob.glob(os.path.join(web, 'node_modules/lxgw-wenkai-gb-web/lxgwwenkaigb-regular/*.woff2'))):
    f = TTFont(p)
    cmap = set(f.getBestCmap())
    if cmap & wanted:
        f.flavor = None
        tmp = p.split('/')[-1] + '.ttf'
        f.save(os.path.join('/tmp' if False else os.environ.get('TMPDIR', '.'), tmp))
        slices.append(os.path.join(os.environ.get('TMPDIR', '.'), tmp))
        covered |= cmap & wanted

merged = Merger().merge(slices)
opts = subset.Options(); opts.layout_features = ['*']; opts.name_IDs = ['*']; opts.notdef_outline = True
s = subset.Subsetter(opts); s.populate(unicodes=covered); s.subset(merged)
for rec in merged['name'].names:
    if rec.nameID in (1, 4, 16): rec.string = 'LXGW WenKai GB'
    if rec.nameID == 6: rec.string = 'LXGWWenKaiGB-Regular'
merged.save(out)
missing = wanted - covered
assert len(missing) < 20, f'{len(missing)} characters have no glyph'
print(f'{len(slices)} slices, {len(covered)} glyphs, {len(missing)} missing, {os.path.getsize(out) // 1024} KB')
