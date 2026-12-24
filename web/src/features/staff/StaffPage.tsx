import { InfoHeading } from '../../app/Controls'
import { useState, type FormEvent } from 'react'
import type { Entry } from './api'
import { useStaff, useDeletionReview } from './hooks'
import './staff.css'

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
      await navigator.clipboard.writeText(window.location.origin + '/login')
      setNotice('Dashboard link copied.')
    } catch {
      setNotice('Copy this dashboard link manually: ' + window.location.origin + '/login')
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
      <InfoHeading title="Staff access">Staff can manage members, check people in and record cash payments.</InfoHeading>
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
    <DeletionReview />
  </section>
}

function DeletionReview() {
  const { queue, review } = useDeletionReview()
  const [target, setTarget] = useState('')
  return <section>
    <div className="section-heading">
      <h3>Account deletion requests</h3>
      <button disabled={queue.isFetching || review.isPending} onClick={() => queue.refetch()}>Refresh requests</button>
    </div>
    <p>Check payment disputes and retention obligations before approval. The customer has seven days to confirm in the Android app. Approval alone keeps the account active.</p>
    {review.isError && <p role="alert">Couldn’t save the decision. Refresh requests and check again.</p>}
    {review.isSuccess && <p role="status">Decision saved. The customer can check it in Privacy &amp; data.</p>}
    {queue.isPending ? <p>Loading requests…</p> : queue.isError ? <p role="alert">Couldn’t load requests.</p>
      : !queue.data.length ? <p>No requests awaiting review.</p>
      : queue.data.map(row => <div className="team-row" key={row.request_id}>
        <div><strong>{row.account}</strong><p>Requested {date.format(new Date(row.requested_at))}</p></div>
        {target === row.request_id ? <div className="team-confirm" role="group" aria-label={`Deletion request for ${row.account}`}>
          <p>Allow <strong>{row.account}</strong> to permanently delete their account?</p>
          <button autoFocus disabled={review.isPending} onClick={() => setTarget('')}>Cancel</button>
          <button aria-label={`Decline deletion for ${row.account}`} disabled={review.isPending} onClick={() => review.mutate({target, approve:false})}>Decline</button>
          <button className="danger" aria-label={`Approve deletion for ${row.account}`} disabled={review.isPending} onClick={() => review.mutate({target, approve:true})}>Approve deletion</button>
        </div> : <button aria-label={`Review deletion request for ${row.account}`} disabled={review.isPending} onClick={() => { review.reset(); setTarget(row.request_id) }}>Review</button>}
      </div>)}
  </section>
}
