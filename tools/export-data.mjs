/**
 * Export the web app's radical and pronunciation data as JSON for the iOS app, so both apps read the same notes.
 * The course is not exported: the iOS app reads its own hsk<level>[volume].json files (see Catalog.loadBooks).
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
  const radicals = await vite.ssrLoadModule('/src/data/radicals.ts')
  const pron = await vite.ssrLoadModule('/src/data/pronunciation.ts')
  const guide = await vite.ssrLoadModule('/src/data/pronunciationGuide.ts')

  const write = (name, data) => writeFileSync(resolve(out, name), JSON.stringify(data))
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

  console.log(`${radicals.RADICALS.length} radicals, ${guide.SOUND_GUIDE.length} sounds`)
} finally {
  await vite.close()
}
