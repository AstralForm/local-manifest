export type ParsedDoc = {
  label: string
  url: string
  filename: string
}

export type ParseResult = {
  entity: string | null
  docs: ParsedDoc[]
  omitted: string[]
}

const UI_CHROME = new Set([
  'select an entity',
  'select export type',
  'all',
])

function isUrl(line: string): boolean {
  return /^https?:\/\//i.test(line)
}

function isNoLinks(line: string): boolean {
  return /^no links found$/i.test(line.trim())
}

function isChrome(line: string): boolean {
  return UI_CHROME.has(line.trim().toLowerCase())
}

export function sanitizeFsName(name: string): string {
  let s = name.replace(/[/\\:*?"<>|]/g, '_')
  s = s.replace(/_+/g, '_')
  s = s.replace(/^[\s._]+|[\s._]+$/g, '')
  if (!s || s === '.' || s === '..') return 'entity'
  return s
}

export function parseDump(raw: string): ParseResult {
  const lines = raw.split(/\r?\n/)
  let entity: string | null = null

  for (let i = 0; i < lines.length; i++) {
    if (/^select an entity$/i.test(lines[i].trim())) {
      for (let j = i + 1; j < lines.length; j++) {
        const cand = lines[j].trim()
        if (!cand) continue
        if (isUrl(cand) || isNoLinks(cand) || isChrome(cand)) continue
        // label candidates are usually ALL_CAPS with underscores, but entity names have spaces
        entity = cand
        break
      }
      break
    }
  }

  if (!entity) {
    for (const line of lines) {
      const cand = line.trim()
      if (!cand || isUrl(cand) || isNoLinks(cand) || isChrome(cand)) continue
      entity = cand
      break
    }
  }

  const docs: ParsedDoc[] = []
  const omitted: string[] = []
  const labelCounts = new Map<string, number>()

  for (let i = 0; i < lines.length; i++) {
    const label = lines[i].trim()
    if (!label || isUrl(label) || isNoLinks(label) || isChrome(label)) continue
    if (/^select /i.test(label)) continue

    let next: string | null = null
    for (let j = i + 1; j < lines.length; j++) {
      const t = lines[j].trim()
      if (!t) continue
      next = t
      break
    }
    if (!next) continue

    if (isNoLinks(next)) {
      omitted.push(label)
      continue
    }
    if (!isUrl(next)) continue

    const count = (labelCounts.get(label) ?? 0) + 1
    labelCounts.set(label, count)
    const filename = count === 1 ? `${label}.zip` : `${label}_${count}.zip`
    docs.push({ label, url: next, filename })
  }

  return { entity, docs, omitted }
}
