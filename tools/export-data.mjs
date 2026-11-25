/**
 * Export the web app's course, radical and pronunciation data as JSON for the iOS app,
 * so both apps read the same words, titles and notes.
 * Usage: node tools/export-data.mjs [path/to/learn-chinese]   (default: ../learn-chinese)
 * Output: Baobao/Resources/Data/*.json
 * Data licences are listed in the web app's src/data/LICENSES.md (copied next to the output).
 */
import { mkdirSync, writeFileSync, copyFileSync } from 'node:fs'
import { resolve } from 'node:path'
import { createRequire } from 'node:module'

const here = import.meta.dirname
const web = resolve(process.argv[2] ?? resolve(here, '../../learn-chinese'))
const out = resolve(here, '../Baobao/Resources/Data')
mkdirSync(out, { recursive: true })

// The web data files use the @/ alias and JSON imports; Vite resolves both exactly as the web app does.
const require = createRequire(resolve(web, 'package.json'))
const { createServer } = await import(require.resolve('vite'))
const vite = await createServer({ root: web, logLevel: 'error', server: { middlewareMode: true }, appType: 'custom' })
try {
  const course = await vite.ssrLoadModule('/src/data/course.ts')
  const radicals = await vite.ssrLoadModule('/src/data/radicals.ts')
  const pron = await vite.ssrLoadModule('/src/data/pronunciation.ts')
  const guide = await vite.ssrLoadModule('/src/data/pronunciationGuide.ts')

  const book = (b) => ({
    version: b.version, level: b.level, textbook: b.textbook,
    lessons: b.lessons.map((l) => ({
      id: l.id, number: l.number, title: l.title, titlePinyin: l.titlePinyin ?? '', titleEn: l.titleEn ?? '', volume: l.volume ?? null,
      words: l.words.map((w) => ({ id: w.id, hanzi: w.hanzi, pinyin: w.pinyin, pos: w.pos, meaning: w.meaning, emoji: w.emoji ?? null })),
    })),
  })
  const write = (name, data) => writeFileSync(resolve(out, name), JSON.stringify(data))
  write('courses.json', [...course.HSK2_BOOKS, ...course.HSK3_BOOKS].map(book))
  write('radicals.json', { groups: radicals.RADICAL_GROUPS, radicals: radicals.RADICALS.map((r) => ({ ...r, full: r.full ?? null })) })
  copyFileSync(resolve(web, 'src/data/radicalChars.json'), resolve(out, 'radicalChars.json'))
  write('pronunciation.json', {
    tones: guide.TONE_GUIDE,
    tonePairs: pron.TONE_PAIRS.map((p) => ({ tones: p.tones, hanzi: p.hanzi, pinyin: p.pinyin, meaning: p.vi })),
    sounds: guide.SOUND_GUIDE,
    groups: guide.SOUND_GROUPS,
    lessons: pron.PRON_LESSONS.map((l) => ({ ...l, items: l.items.map((i) => ({ hanzi: null, meaning: null, label: null, note: null, ...i })) })),
  })
  copyFileSync(resolve(web, 'src/data/LICENSES.md'), resolve(out, 'LICENSES.md'))

  const books = [...course.HSK2_BOOKS, ...course.HSK3_BOOKS]
  const lessons = books.reduce((n, b) => n + b.lessons.length, 0)
  const words = books.reduce((n, b) => n + b.lessons.reduce((m, l) => m + l.words.length, 0), 0)
  // Self-check: the iOS app relies on every lesson id being unique and every word having text.
  const ids = new Set(books.flatMap((b) => b.lessons.map((l) => l.id)))
  if (ids.size !== lessons) throw new Error('Duplicate lesson ids')
  if (books.some((b) => b.lessons.some((l) => l.words.some((w) => !w.hanzi || !w.meaning)))) throw new Error('A word is missing its hanzi or meaning')
  console.log(`${books.length} books, ${lessons} lessons, ${words} words, ${radicals.RADICALS.length} radicals, ${guide.SOUND_GUIDE.length} sounds`)
} finally {
  await vite.close()
}
