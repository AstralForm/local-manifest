import { useMemo, useState } from 'react'
import { APP_VERSION } from './lib/config'
import { generateScript } from './lib/generateScript'
import { parseDump, sanitizeFsName } from './lib/parseDump'
import './index.css'

function downloadText(filename: string, contents: string) {
  const blob = new Blob([contents], { type: 'text/x-shellscript;charset=utf-8' })
  const url = URL.createObjectURL(blob)
  const a = document.createElement('a')
  a.href = url
  a.download = filename
  a.click()
  URL.revokeObjectURL(url)
}

export default function App() {
  const [dump, setDump] = useState('')
  const parsed = useMemo(() => parseDump(dump), [dump])
  const entity = parsed.entity?.trim() || ''
  const safeName = entity ? sanitizeFsName(entity) : 'entity'
  const canGenerate = parsed.docs.length > 0 && !!entity

  const onGenerate = () => {
    if (!canGenerate) return
    const script = generateScript({
      defaultEntity: entity,
      docs: parsed.docs,
    })
    downloadText(`${safeName}.sh`, script)
  }

  const onCopyCommands = async () => {
    const cmds = `cd ~/Downloads\nchmod +x '${safeName}.sh'\n./'${safeName}.sh'`
    await navigator.clipboard.writeText(cmds)
  }

  return (
    <div className="app">
      <header className="hero">
        <div className="badge">AO · Bulk Export · {APP_VERSION}</div>
        <h1 className="brand">
          Bulk Export
          <br />
          <span>Script Generator</span>
        </h1>
        <p className="lede">
          Paste a Rippling bulk-export dump. Get a macOS-ready V5 Bash script with downloads,
          optional Jira, and optional Slack — no broken chmod, no emoji Slack junk.
        </p>
      </header>

      <div className="layout">
        <section className="panel">
          <h2>Raw dump</h2>
          <textarea
            className="dump"
            value={dump}
            onChange={(e) => setDump(e.target.value)}
            placeholder={`Select an entity\n\nAcme Corporation\n...\nPAYSTUB\nhttps://...`}
            spellCheck={false}
          />
          {!dump.trim() ? (
            <p className="hint">Paste the export text including entity name, labels, and URLs.</p>
          ) : null}
          {dump.trim() && parsed.docs.length === 0 ? (
            <p className="error">No downloadable links were detected.</p>
          ) : null}
          {dump.trim() && !entity ? (
            <p className="error">Could not detect entity name. Check the dump starts with “Select an entity”.</p>
          ) : null}
        </section>

        <section className="panel">
          <h2>Parsed preview</h2>
          <div className="meta">
            <div className="meta-row">
              <span>Entity</span>
              <strong>{entity || '—'}</strong>
            </div>
            <div className="meta-row">
              <span>Script file</span>
              <strong>{canGenerate ? `${safeName}.sh` : '—'}</strong>
            </div>
            <div className="meta-row">
              <span>Downloads</span>
              <strong>{parsed.docs.length}</strong>
            </div>
            <div className="meta-row">
              <span>Omitted (no links)</span>
              <strong>{parsed.omitted.length}</strong>
            </div>
          </div>

          <ul className="list">
            {parsed.docs.map((d) => (
              <li key={`${d.label}-${d.filename}`}>
                <span>{d.label}</span>
                <span className="ok">{d.filename}</span>
              </li>
            ))}
            {parsed.omitted.map((label) => (
              <li key={`omit-${label}`}>
                <span>{label}</span>
                <span className="skip">skipped</span>
              </li>
            ))}
          </ul>

          <div className="actions">
            <button className="btn btn-primary" disabled={!canGenerate} onClick={onGenerate}>
              Download {APP_VERSION} script
            </button>
            <button className="btn btn-ghost" disabled={!canGenerate} onClick={onCopyCommands}>
              Copy run commands
            </button>
          </div>

          <p className="hint">
            After download:
            <br />
            <code>
              chmod +x '{safeName}.sh' && ./'{safeName}.sh'
            </code>
          </p>
        </section>
      </div>

      <p className="footer-note">
        Client-side only · embeds V5 Jira/Slack defaults · Senior Lead menu 1–6 including Arham Dharewa
      </p>
    </div>
  )
}
