import { InfoHeading } from '../../app/Controls'
import { QRCodeSVG } from 'qrcode.react'
import { useEffect, useRef, useState, type FormEvent } from 'react'
import { useTags, useRotatingCode } from './useTags'
import './tags.css'

type Action = { label: string, id?: string, qrGym?: string }

export default function TagsPage({ owner }: {owner: boolean}) {
  const { tags, save } = useTags()
  const [display, setDisplay] = useState<string>()
  const [action, setAction] = useState<Action | null>(null)
  return (
    <section className="panel tags">
      <div className="section-heading">
        <InfoHeading title="Entrance tags">Members tap the NFC stickers at the entrance to check in. Only owners can add or deactivate tags.</InfoHeading>
        {owner && <button className="primary" onClick={() => setAction({label:''})}>+ Add tag</button>}
      </div>
      {tags.isPending ? <p role="status">Loading tags…</p>
        : tags.isError ? <p role="alert">Couldn’t load tags. <button onClick={() => tags.refetch()}>Retry</button></p>
        : !tags.data.length ? <p>No entrance tags registered.</p>
        : <ul>{tags.data.map(tag => (
          <li key={tag.id}>
            <div><strong>{tag.label}</strong><p>Tag ending in {tag.id.slice(-8)}</p></div>
            <span className={tag.is_active ? 'enabled' : ''}>{tag.is_active ? 'Active' : 'Inactive'}</span>
            {owner && tag.is_active && <button className="qr-link" aria-label={`Live QR for ${tag.label}, ending ${tag.id.slice(-8)}`} onClick={()=>setDisplay(tag.id)}>Live QR</button>}
            {owner && tag.is_active && <button className="qr-link" aria-label={`Show QR for ${tag.label}, ending ${tag.id.slice(-8)}`} onClick={()=>setAction({...tag,qrGym:tag.gym_id})}>Show QR</button>}
            {owner && tag.is_active && <button aria-label={`Deactivate ${tag.label}, ending ${tag.id.slice(-8)}`} onClick={() => setAction(tag)}>Deactivate</button>}
          </li>
        ))}</ul>}
      {display && owner && <LiveQR tag={display} close={()=>setDisplay(undefined)}/>}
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
      onCancel={e => { e.preventDefault(); if (!busy && (!payload || action.qrGym)) close() }}>
      {action.qrGym ? <>
        <h2 id="tag-title">{action.label}</h2>
        <p>Paste the original NFC text for this tag. The QR is generated in this browser. The gym verifies the token at check-in.</p>
        <label>Tag text<input autoComplete="off" type="password" value={payload} onChange={e=>setPayload(e.target.value.trim())}/></label>
        {payload && (payload.startsWith('gymtara:v1:'+action.qrGym+':'+action.id+':') && /^[a-zA-Z0-9_-]{32,128}$/.test(payload.split(':').slice(4).join(':'))
          ? <EntranceQR value={payload}/> : <p role="alert">Use the full text from this tag.</p>)}
        <button className="primary" onClick={close}>Done</button>
      </> : payload ? <>
        <h2 id="tag-title">Write your sticker</h2>
        <p>Save this as one NDEF text record. This is the only time the full text is shown. Keep it private.</p>
        <textarea value={payload} readOnly aria-label="NFC tag text" rows={6} onFocus={e => e.target.select()} />
        <button className="primary" onClick={copy}>{copied ? 'Copied' : 'Copy tag text'}</button>
        <EntranceQR value={payload}/>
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

function EntranceQR({value}:{value:string}) {
  function download(){
    const svg=document.getElementById('entrance-qr')
    if(!svg)return
    const link=document.createElement('a')
    link.href=URL.createObjectURL(new Blob([new XMLSerializer().serializeToString(svg)],{type:'image/svg+xml'}))
    link.download='gymtara-entrance.svg'
    link.click()
    setTimeout(()=>URL.revokeObjectURL(link.href),1000)
  }
  return <div className="entrance-qr">
    <QRCodeSVG value={value} id="entrance-qr" size={320} marginSize={4} level="M" title="GymTara entrance QR"/>
    <button onClick={download}>Download QR for printing</button>
    <p>Keep this code at the entrance. A photo can be reused.</p>
  </div>
}

function LiveQR({tag,close}:{tag:string,close:()=>void}) {
  const dialog = useRef<HTMLDialogElement>(null)
  const {value, error, offline} = useRotatingCode(tag)
  const status = offline ? 'Offline. Reconnect to display a fresh code.'
    : error ? 'Code unavailable. Retrying…' : 'Getting a fresh code…'
  useEffect(()=>{
    const el = dialog.current!
    el.showModal()
    return ()=>el.close()
  },[])
  return <dialog className="tag-dialog" aria-labelledby="live-heading" ref={dialog}
    onCancel={close}>
    <h2 id="live-heading">Scan to check in</h2>
    <p>Open the GymTara scanner. This code changes every 45 seconds.</p>
    <div className="entrance-qr">
      {value ? <QRCodeSVG value={value} size={320} marginSize={4} level="M" title="Live entrance QR"/>
        : <p role="status">{status}</p>}
    </div>
    <button className="back" onClick={close}>Close display</button>
  </dialog>
}
