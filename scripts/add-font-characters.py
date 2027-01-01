#!/usr/bin/env python3
"""Adds to the app's Chinese font the characters that Explore's names and texts use and it lacks. Needs fontTools.

    python3 scripts/add-font-characters.py <folder of lxgwwenkaigb-regular .woff2 files>

The folder comes from the npm package lxgw-wenkai-gb-web, of the font's own version (now 1.530; SIL OFL).
"""
import copy, json, sys
from pathlib import Path
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parent.parent
FONT, DATA = ROOT / "Shared/Fonts/LXGWWenKaiGB-Baobao.ttf", ROOT / "App/Resources/Data"
version = lambda f: f["name"].getDebugName(5)

font = TTFont(FONT)
text = (DATA / "explore-places.json").read_text() + "".join(r["zh"] for k in ("regions", "areas") for r in json.loads((DATA / "explore-map.json").read_text())[k])
need = {ord(c) for c in text if "\u4e00" <= c <= "\u9fff"} - set(font.getBestCmap())
print("missing:", "".join(map(chr, sorted(need))) or "none")
for path in sorted(Path(sys.argv[1]).glob("*.woff2")) if need else []:
    web = TTFont(path)
    names = web.getBestCmap()
    for u in sorted(need & set(names)):
        assert version(web) == version(font), "another version of the font"
        glyph = web["glyf"][names[u]]
        assert not glyph.isComposite()
        glyph.expand(web["glyf"]); glyph = copy.deepcopy(glyph); glyph.removeHinting()
        name = f"uni{u:04X}"
        font["glyf"][name] = glyph; font["hmtx"][name] = web["hmtx"][names[u]]; font["vmtx"][name] = web["vmtx"][names[u]]
        for table in font["cmap"].tables:
            if table.isUnicode(): table.cmap[u] = name
        need.discard(u)
assert not need, f"not in the package: {need}"
font.save(FONT)
