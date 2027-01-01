# Course data sources

The course is New HSK (HSK 3.0, Giáo trình New HSK 1–4), one user-supplied JSON file per textbook in `vocabulary/` (`hsk1.json` … `hsk4b.json`), the same files as the web app's `src/data/vocabulary`. Each keeps the lesson titles (Chinese and Vietnamese) and each word's characters, pinyin, part of speech, Vietnamese meaning and emoji. The app does not bundle the books' PDFs, texts or exercises.

The grammar of each lesson is in `grammar/`, one JSON file per textbook, the same files as the web app's `src/data/grammar`.

## Explore's map

`explore-map.json` is made by `scripts/build-explore-map.py` from Natural Earth 1:10m (https://github.com/nvkelso/natural-earth-vector, master at `ca96624`, version 5.2.0-pre, taken 2026-12-31), public domain; no attribution is required. Made with Natural Earth.

- Layers used: provinces, countries, rivers and lakes. Lines are simplified to 0.35 km (5 km for the whole-country view, 9 km for other countries), and islands under 4 km² (600 km² for other countries) are dropped.
- Left out: the Paracel Islands, which Natural Earth files under China in both its province and its country layer; the Spratly Islands; Scarborough Reef; Taiwan. No maritime line layer is used. The script fails if any of them gets in, and the app's self-check looks again.
- Other land borders follow Natural Earth, which draws who administers a place: Aksai Chin on China's side, Arunachal Pradesh on India's.
- The areas inside provinces (cities, autonomous prefectures, prefectures, leagues, and Hainan's and Hubei's counties) are from "China - Subnational Administrative Boundaries", HDX COD-AB, by OCHA, published through FAO (https://data.humdata.org/dataset/cod-ab-chn, `chn_admin_boundaries.geojson.zip`, boundaries of 2024-02-22, taken 2027-01-01), CC BY-IGO 3.0 (http://creativecommons.org/licenses/by/3.0/igo/legalcode). Changed here: only the borders between two areas of a province are used, cut off at or led on to Natural Earth's province borders and simplified to 0.6 km; Laiwu is part of Jinan, as since 2019; the area the source calls "Sansha" lies on Wenchang, on Hainan, and is named so; its Paracel, Spratly, Senkaku and Scarborough entries are not used. OCHA does not endorse this map.
- The Huangpu's course is © OpenStreetMap contributors (https://www.openstreetmap.org/copyright, ways 47088277 and 262965848, taken 2027-01-01), ODbL 1.0, simplified to 50 m. Rivers are drawn at a width typical of their rank, not their true one. Shanghai's sights are moved up to 5 km apart so that each can be seen, all on their true bank of it.
- The areas' Chinese, pinyin and Vietnamese names (`scripts/explore-areas.tsv`) are written for this app, and were checked against Wikidata's labels (CC0).
- The pictures (`App/Design/Explore/`) and the icons are drawn in code for this app; none is traced from a photo or another drawing.

`explore-places.json` is written for this app. Facts and most coordinates come from the English Wikipedia articles named in each entry's `sources` (read 2026-12-31; CC BY-SA 4.0), told in our own words in Vietnamese; the app links to them. Some coordinates and widely known details are from general knowledge. Food, animals and customs stand at one typical spot in their region, not at an exact location.

The Chinese font (`Shared/Fonts/LXGWWenKaiGB-Baobao.ttf`, a subset of LXGW WenKai GB 1.530, SIL OFL 1.1) got the characters Explore needs from the npm package `lxgw-wenkai-gb-web`, by `scripts/add-font-characters.py`.

## Radicals

- Character → radical and decomposition: Make Me a Hanzi `dictionary.txt` (https://github.com/skishore/makemeahanzi), derived from Unihan and CJKlib, LGPL-3.0-or-later. Converted by `scripts/build-radicals.mjs` → `src/data/radicalChars.json` (only the characters in the course vocabularies).
- Radical meanings and notes: `src/data/radicals.ts`, written for this app.
- Radical strokes drawn in colour come from Hanzi Writer's character data (`radStrokes`), loaded at runtime.
