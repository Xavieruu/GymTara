import { useEffect, useRef, useState, type FormEvent } from 'react'
import { useTags } from './useTags'
import './tags.css'

type Action = { label: string, id?: string }

export default function TagsPage({ owner }: {owner: boolean}) {
  const { tags, save } = useTags()
  const [action, setAction] = useState<Action | null>(null)
  return (
    <section className="panel tags">
      <div className="section-heading">
        <div><h2>Entrance tags</h2>
          <p>{owner ? 'Manage the NFC stickers members tap to check in.' : 'Only the gym owner can change tags.'}</p>
        </div>
        {owner && <button className="primary" onClick={() => setAction({label:''})}>+ Add tag</button>}
      </div>
      {tags.isPending ? <p role="status">Loading tags…</p>
        : tags.isError ? <p role="alert">Couldn’t load tags. <button onClick={() => tags.refetch()}>Retry</button></p>
        : !tags.data.length ? <p>No entrance tags registered.</p>
        : <ul>{tags.data.map(tag => (
          <li key={tag.id}>
            <div><strong>{tag.label}</strong><p>Tag ending in {tag.id.slice(-8)}</p></div>
            <span className={tag.is_active ? 'enabled' : ''}>{tag.is_active ? 'Active' : 'Inactive'}</span>
            {owner && tag.is_active && <button onClick={() => setAction(tag)}>Deactivate</button>}
          </li>
        ))}</ul>}
      {action && owner && <TagDialog action={action} save={save} close={() => setAction(null)} />}
    </section>
  )
}

function TagDialog({action, save, close}: {action: Action, save: ReturnType<typeof useTags>['save'], close: () => void}) {
  const dialog = useRef<HTMLDialogElement>(null)
  const [busy, setBusy] = useState(false)
  const [payload, setPayload] = useState('')
  const [error, setError] = useState('')
  const [copied, setCopied] = useState(false)
  useEffect(() => {
    const el = dialog.current!
    el.showModal()
    return () => el.close()
  }, [])

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (busy || payload) return
    const label = action.id ? action.label : String(new FormData(event.currentTarget).get('label')).trim()
    if (!label) return setError('Enter a label for this sticker.')
    setError('')
    setBusy(true)
    try {
      const result = await save(label, action.id)
      if (result) setPayload(result)
      else close()
    } catch {
      setError('Couldn’t confirm the change. Check the tag list before retrying.')
    } finally {
      setBusy(false)
    }
  }

  async function copy() {
    try {
      await navigator.clipboard.writeText(payload)
      setCopied(true)
    } catch {
      setError('Select the text and copy it manually.')
    }
  }

  return (
    <dialog className="tag-dialog" ref={dialog} aria-labelledby="tag-title"
      onCancel={e => { e.preventDefault(); if (!busy && !payload) close() }}>
      {payload ? <>
        <h2 id="tag-title">Write your sticker</h2>
        <p>Save this as one NDEF text record. This is the only time the full text is shown. Keep it private.</p>
        <textarea value={payload} readOnly aria-label="NFC tag text" rows={6} onFocus={e => e.target.select()} />
        <button className="primary" onClick={copy}>{copied ? 'Copied' : 'Copy tag text'}</button>
        <button className="back" onClick={close}>Done</button>
      </> : <form onSubmit={submit}>
        <h2 id="tag-title">{action.id ? 'Deactivate this tag?' : 'Add an entrance tag'}</h2>
        {action.id ? <p>Members will no longer be able to use <strong>{action.label}</strong>. This cannot be undone.</p>
          : <label>Location<input name="label" required maxLength={60} placeholder="Main entrance" /></label>}
        <button className="primary" disabled={busy}>{busy ? 'Saving…' : action.id ? 'Deactivate tag' : 'Generate tag text'}</button>
        <button type="button" className="back" disabled={busy} onClick={close}>Cancel</button>
      </form>}
      {error && <p role="alert">{error}</p>}
    </dialog>
  )
}
