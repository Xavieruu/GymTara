import { useState, type FormEvent } from 'react'
import type { Entry } from './api'
import { useStaff } from './hooks'
import './staff.css'

const loginUrl = window.location.origin + '/login'
const date = new Intl.DateTimeFormat('en-PH', { dateStyle: 'medium', timeZone: 'Asia/Manila' })

export default function StaffPage() {
  const { list, change } = useStaff()
  const [email, setEmail] = useState('')
  const [confirm, setConfirm] = useState<Entry>()
  const [notice, setNotice] = useState('')
  const busy = change.isPending
  const entries = list.data ?? []

  const confirming = entries.find(row => row.entry_id === confirm?.entry_id && row.added_at === confirm?.added_at)

  async function copyLink() {
    try {
      await navigator.clipboard.writeText(loginUrl)
      setNotice('Dashboard link copied.')
    } catch {
      setNotice('Copy this dashboard link manually: ' + loginUrl)
    }
  }

  function invite(event: FormEvent) {
    event.preventDefault()
    if (busy) return
    setNotice('')
    change.mutate(email, { onSuccess: () => {
      setNotice('Invitation ready for ' + email.trim() + '. Share the dashboard link with them.')
      setEmail('')
    } })
  }

  function remove(row: Entry) {
    setNotice('')
    change.mutate(row, { onSuccess: () => {
      setConfirm(undefined)
      setNotice(row.kind === 'pending' ? 'Invitation cancelled.' : 'Staff access revoked for ' + row.email + '.')
    } })
  }

  return <section className="panel team">
    <div className="section-heading">
      <div><h2>Staff access</h2><p>Staff can manage members, check people in and record cash payments.</p></div>
      <button disabled={list.isFetching || busy} onClick={() => list.refetch()}>Refresh</button>
    </div>
    <form onSubmit={invite}>
      <label htmlFor="staff-email">Staff email address</label>
      <div className="invite-row">
        <input id="staff-email" type="email" placeholder="name@example.com" autoComplete="off"
          required maxLength={254} value={email} disabled={busy || !!confirming}
          onChange={event => { setEmail(event.target.value); change.reset(); setNotice('') }} />
        <button className="primary" disabled={busy || !!confirming}>{busy && !confirming ? 'Adding…' : 'Add staff'}</button>
      </div>
      <p>No email is sent. Share the dashboard link with the person.
        They have 7 days to sign in with the approved Google account and accept. Existing accounts can also use a password.</p>
      <button type="button" onClick={copyLink}>Copy dashboard link</button>
    </form>
    {notice && <p role="status">{notice}</p>}
    {change.isError && <p role="alert">{change.error.message}</p>}
    {list.isPending ? <p role="status">Loading staff…</p> : list.isError
      ? <p role="alert">Couldn’t load staff. Refresh to try again.</p>
      : ['active', 'pending'].map(group => {
        const rows = entries.filter(row => (row.kind === 'pending') === (group === 'pending'))
        if (!rows.length && group === 'pending') return null
        return <section key={group}>
          <h3>{group === 'pending' ? 'Pending invitations' : 'Active team'} ({rows.length})</h3>
          {rows.map(row => {
            const pending = row.kind === 'pending'
            const action = pending ? 'Cancel invitation' : 'Revoke access'
            return <div className="team-row" key={row.entry_id}>
              <div><strong>{row.email}</strong>
                <p>{pending ? 'Expires ' : 'Added '}{date.format(new Date(pending ? row.expires_at : row.added_at))}</p>
              </div>
              <span>{pending ? 'Pending' : row.kind === 'owner' ? 'Owner' : 'Staff'}</span>
              {row.kind !== 'owner' && (confirming === row
                ? <div className="team-confirm">
                    <p>{pending ? 'Cancel this invitation?' : 'Remove dashboard access? Their account and past activity will be kept.'}</p>
                    <button disabled={busy} onClick={() => { setConfirm(undefined); change.reset() }}>Keep</button>
                    <button className="danger" disabled={busy} onClick={() => remove(row)}>Confirm {pending ? 'cancellation' : 'revocation'}</button>
                  </div>
                : <button className="danger" disabled={busy} aria-label={action + ' for ' + row.email}
                    onClick={() => { setConfirm(row); change.reset(); setNotice('') }}>{action}</button>)}
            </div>
          })}
        </section>
      })}
  </section>
}
