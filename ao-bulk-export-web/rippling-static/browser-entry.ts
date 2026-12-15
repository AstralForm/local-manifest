import { parseDump, sanitizeFsName } from '../src/lib/parseDump'
import { generateScript } from '../src/lib/generateScript'

function render() {
  const dumpEl = document.getElementById('dump') as HTMLTextAreaElement
  const parsed = parseDump(dumpEl.value)
  const entity = (parsed.entity || '').trim()
  const safe = entity ? sanitizeFsName(entity) : 'entity'
  const can = parsed.docs.length > 0 && !!entity
  ;(document.getElementById('entity') as HTMLElement).textContent = entity || '—'
  ;(document.getElementById('scriptFile') as HTMLElement).textContent = can ? `${safe}.sh` : '—'
  ;(document.getElementById('downloadCount') as HTMLElement).textContent = String(parsed.docs.length)
  ;(document.getElementById('omitCount') as HTMLElement).textContent = String(parsed.omitted.length)
  ;(document.getElementById('runCmd') as HTMLElement).textContent = `chmod +x '${safe}.sh' && ./'${safe}.sh'`
  const listEl = document.getElementById('list') as HTMLElement
  listEl.innerHTML = ''
  for (const d of parsed.docs) {
    const li = document.createElement('li')
    li.innerHTML = '<span></span><span class="ok"></span>'
    li.children[0].textContent = d.label
    li.children[1].textContent = d.filename
    listEl.appendChild(li)
  }
  for (const label of parsed.omitted) {
    const li = document.createElement('li')
    li.innerHTML = '<span></span><span class="skip">skipped</span>'
    li.children[0].textContent = label
    listEl.appendChild(li)
  }
  ;(document.getElementById('downloadBtn') as HTMLButtonElement).disabled = !can
  ;(document.getElementById('copyBtn') as HTMLButtonElement).disabled = !can
  ;(document.getElementById('dumpHint') as HTMLElement).hidden = !!dumpEl.value.trim()
  const dumpError = document.getElementById('dumpError') as HTMLElement
  if (!dumpEl.value.trim()) dumpError.hidden = true
  else if (parsed.docs.length === 0) {
    dumpError.hidden = false
    dumpError.textContent = 'No downloadable links were detected.'
  } else if (!entity) {
    dumpError.hidden = false
    dumpError.textContent = 'Could not detect entity name.'
  } else dumpError.hidden = true
  ;(window as any).__parsed = parsed
  ;(window as any).__safe = safe
  ;(window as any).__entity = entity
}

function boot() {
  const dumpEl = document.getElementById('dump') as HTMLTextAreaElement
  dumpEl.addEventListener('input', render)
  document.getElementById('downloadBtn')!.addEventListener('click', function (this: HTMLButtonElement) {
    if (this.disabled) return
    const script = generateScript({
      defaultEntity: (window as any).__entity,
      docs: (window as any).__parsed.docs,
    })
    const blob = new Blob([script], { type: 'text/plain;charset=utf-8' })
    const a = document.createElement('a')
    a.href = URL.createObjectURL(blob)
    a.download = (window as any).__safe + '.sh'
    a.click()
    URL.revokeObjectURL(a.href)
  })
  document.getElementById('copyBtn')!.addEventListener('click', async function (this: HTMLButtonElement) {
    if (this.disabled) return
    const cmds = `cd ~/Downloads\nchmod +x '${(window as any).__safe}.sh'\n./'${(window as any).__safe}.sh'`
    try { await navigator.clipboard.writeText(cmds) } catch {}
  })
  render()
}

if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', boot)
else boot()
