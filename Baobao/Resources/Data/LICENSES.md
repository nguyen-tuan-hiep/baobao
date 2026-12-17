# Course data sources

The course is New HSK (HSK 3.0, Giáo trình New HSK 1–4), one user-supplied JSON file per textbook in `src/data/books/` (`hsk1.json` … `hsk4b.json`), the same files as the iOS app's `Baobao/Resources/Data`. Each keeps the lesson titles (Chinese and Vietnamese) and each word's characters, pinyin, part of speech, Vietnamese meaning and emoji. The app does not bundle the books' PDFs, texts, grammar or exercises.

## Radicals

- Character → radical and decomposition: Make Me a Hanzi `dictionary.txt` (https://github.com/skishore/makemeahanzi), derived from Unihan and CJKlib, LGPL-3.0-or-later. Converted by `scripts/build-radicals.mjs` → `src/data/radicalChars.json` (only the characters in the course vocabularies).
- Radical meanings and notes: `src/data/radicals.ts`, written for this app.
- Radical strokes drawn in colour come from Hanzi Writer's character data (`radStrokes`), loaded at runtime.
