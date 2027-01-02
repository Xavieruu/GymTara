import PasswordForm from '../features/auth/pages/PasswordForm'
import { useId, useRef, useState, type ReactNode } from 'react'

function Sheet({title, label, icon, children}: {
  title: string, label: string, icon: ReactNode, children: ReactNode
}) {
  const [open, setOpen] = useState(false)
  const dialog = useRef<HTMLDialogElement>(null)
  const heading = useId()
  return <>
    <button type="button" className="icon-control" aria-label={label} title={label} aria-haspopup="dialog"
      onClick={() => { setOpen(true); dialog.current?.showModal() }}>{icon}</button>
    <dialog ref={dialog} className="sheet" aria-labelledby={heading} onClose={() => setOpen(false)}
      onClick={event => { if (event.target === event.currentTarget) dialog.current?.close() }}>
      <div className="sheet-inner">
        <div className="sheet-header">
          <h2 id={heading}>{title}</h2>
          <button className="icon-control" type="button" aria-label="Close" onClick={() => dialog.current?.close()}>
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true"><path d="M6 6l12 12M6 18L18 6"/></svg>
          </button>
        </div>
        {open && children}
      </div>
    </dialog>
  </>
}

export function InfoHeading({title, children}: {title: string, children: ReactNode}) {
  return <div className="info-heading">
    <h2>{title}</h2>
    <Sheet label={'About ' + title} title={title} icon={
      <svg width="21" height="21" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" aria-hidden="true">
        <circle cx="12" cy="12" r="9.5"/><path d="M11 11h1v5m-1 0h2m-1-9v.2"/>
      </svg>
    }><p>{children}</p></Sheet>
  </div>
}

export function Settings({ canSetPassword }: { canSetPassword: boolean }) {
  const [dark, setDark] = useState(() => document.documentElement.dataset.theme === 'dark')
  const [error, setError] = useState(false)
  function change() {
    const theme = dark ? 'light' : 'dark'
    document.documentElement.dataset.theme = theme
    setDark(!dark)
    try {
      localStorage.setItem('gymtara.appearance', theme)
      setError(false)
    } catch { setError(true) }
  }
  return <Sheet label="Settings" title="Settings" icon={
    <svg width="23" height="23" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" aria-hidden="true">
      <path d="M3 6h4m4 0h10M3 12h11m4 0h3M3 18h5m4 0h9"/><circle cx="9" cy="6" r="2"/><circle cx="16" cy="12" r="2"/><circle cx="10" cy="18" r="2"/>
    </svg>
  }>
    <button type="button" role="switch" aria-checked={dark} className="appearance" onClick={change}>Dark mode<span/></button>
    {canSetPassword && <PasswordForm />}
    {error && <p role="alert">Appearance changed for this session only.</p>}
  </Sheet>
}
