import { useEffect, useRef, useState } from 'react'
import { pesoPrice } from '../../plans/plan'
import { useCash, useDetail, useHistory, useManage, useManualEntry } from '../hooks/useMembers'
import { entryMessage, memberName, memberCode, manilaDate, manilaTime, type Member } from '../member'

import { Visits } from './Visits'
import { Management } from './Management'
import '../members.css'

export default function MemberDialog({
  member,
  close,
  owner,
  initial = 'Payments',
}: {
  member: Member
  close: () => void
  owner: boolean
  initial?: string
}) {
  const [tab, setTab] = useState(initial)
  const [page, setPage] = useState(0)
  const save = useManage()
  const dialog = useRef<HTMLDialogElement>(null)
  const [confirming, setConfirming] = useState(false)
  const target = member.membership_id
  const detail = useDetail(target)
  const cash = useCash()
  const entry = useManualEntry()
  const [admitting, setAdmitting] = useState(false)
  const busy = cash.isPending || save.isPending || entry.isPending
  const history = useHistory(target, page, tab !== 'Payments')
  const visits = history.data
  const info = detail.data
  const quote = info?.quote

  useEffect(() => {
    const el = dialog.current!
    el.showModal()
    return () => el.close()
  }, [])

  return (
    <dialog
      ref={dialog}
      className="member-dialog"
      aria-labelledby="member-name"
      onCancel={(event) => {
        event.preventDefault()
        if (!busy) close()
      }}
    >
      <div className="section-heading">
        <div>
          <h2 id="member-name">{memberName(member)}</h2>
          <p>
            {member.username && member.full_name && member.full_name + ' · '}#{memberCode(target)} ·{' '}
            {info?.email}
          </p>
        </div>
        <button disabled={busy} onClick={close}>
          Close
        </button>
      </div>
      {cash.isSuccess && (
        <p className="cash-success" role="status">
          Cash recorded · Receipt #{cash.data.slice(-8).toUpperCase()}
        </p>
      )}
      {detail.isPending ? (
        <p role="status">Loading membership…</p>
      ) : detail.isError ? (
        <p role="alert">
          Couldn’t load membership. <button onClick={() => detail.refetch()}>Retry</button>
        </p>
      ) : (
        info && (
          <>
            <div className="switcher" role="group" aria-label="Member information">
              {(owner ? ['Payments', 'Check-ins', 'Manage'] : ['Payments', 'Check-ins']).map((item) => (
                <button
                  key={item}
                  disabled={busy}
                  aria-pressed={tab === item}
                  onClick={() => {
                    setTab(item)
                    setConfirming(false)
                    save.reset()
                    setAdmitting(false)
                    entry.reset()
                  }}
                >
                  {item}
                </button>
              ))}
            </div>
            {tab === 'Payments' ? (
              <>
                <div className="cash-ticket">
                  <strong>{info.plan || 'No plan selected'}</strong>
                  <p>
                    {info.status === 'revoked'
                      ? 'Access revoked'
                      : info.expiry
                        ? 'Valid through ' + manilaDate(info.expiry)
                        : info.visits != null
                          ? info.visits + ' visits left'
                          : 'Pending activation'}
                  </p>
                  {quote && info.amount != null && !cash.isSuccess && (
                    <>
                      <div className="cash-price">
                        <span>Cash due</span>
                        <strong>{pesoPrice(info.amount)}</strong>
                      </div>
                      <p>
                        {info.new_expiry
                          ? 'Paid through ' + manilaDate(info.new_expiry)
                          : 'Add ' + info.added_visits + ' visits · ' + info.new_visits + ' total'}
                      </p>
                    </>
                  )}
                </div>
                {cash.isError ? (
                  <div role="alert">
                    Payment unconfirmed. Check payment history before trying again.
                    <button
                      className="primary"
                      onClick={() => {
                        setConfirming(false)
                        cash.reset()
                        detail.refetch()
                      }}
                    >
                      Reload history
                    </button>
                  </div>
                ) : cash.isSuccess ? (
                  <button className="primary" onClick={close}>
                    Done
                  </button>
                ) : info.reason ? (
                  <p className="cash-reason">{info.reason}</p>
                ) : (
                  quote &&
                  info.amount != null &&
                  (confirming ? (
                    <div className="cash-confirm">
                      <p>
                        Confirm only after receiving cash from this member. This will update their access
                        immediately.
                      </p>
                      <button
                        className="primary"
                        disabled={cash.isPending || detail.isFetching}
                        onClick={() => cash.mutate({ target, confirmation: quote })}
                      >
                        {cash.isPending ? 'Recording…' : 'Confirm ' + pesoPrice(info.amount) + ' received'}
                      </button>
                      <button className="back" disabled={cash.isPending} onClick={() => setConfirming(false)}>
                        Cancel
                      </button>
                    </div>
                  ) : (
                    <button
                      className="primary"
                      disabled={detail.isFetching}
                      onClick={() => setConfirming(true)}
                    >
                      Record cash payment
                    </button>
                  ))
                )}
                <h3>Payment history</h3>
                {!info.payments.length && <p>No payments yet.</p>}
                <ul>
                  {info.payments.map((payment) => (
                    <li key={payment.id}>
                      <div>
                        <strong>
                          {payment.provider === 'cash' ? 'Cash' : 'PayMongo'} · {payment.status}
                        </strong>
                        <p>
                          {payment.paid_at && manilaDate(payment.paid_at) + ' · '}#
                          {payment.id.slice(-8).toUpperCase()}
                        </p>
                      </div>
                      <strong>{pesoPrice(payment.amount)}</strong>
                    </li>
                  ))}
                </ul>
              </>
            ) : history.isError ? (
              <p role="alert">
                Couldn’t load history. <button onClick={() => history.refetch()}>Retry</button>
              </p>
            ) : !visits ? (
              <p role="status">Loading history…</p>
            ) : tab === 'Manage' && owner ? (
              <Management
                member={member}
                archived={visits.archived}
                revoked={info.status === 'revoked'}
                save={save}
                close={close}
              />
            ) : (
              <>
                <div className="cash-ticket">
                  <strong>
                    {visits.total} {visits.total === 1 ? 'check-in' : 'check-ins'} · {visits.days}{' '}
                    {visits.days === 1 ? 'distinct day' : 'distinct days'}
                  </strong>
                  <p>
                    {visits.latest
                      ? 'Last visit · ' + manilaDate(visits.latest) + ' at ' + manilaTime(visits.latest).replace(' ', '\u00a0')
                      : 'No visits recorded'}
                  </p>
                </div>
                <div className="desk-entry">
                  {entry.isError ? (
                    <p role="alert">
                      Check-in unconfirmed. Refresh visits and check the latest time before retrying.
                    </p>
                  ) : entry.data ? (
                    <p
                      className={entry.data.ok ? 'cash-success' : ''}
                      role={entry.data.ok ? 'status' : 'alert'}
                    >
                      {entryMessage(entry.data)}
                    </p>
                  ) : info.status !== 'active' ? (
                    <p>
                      {info.status === 'revoked'
                        ? 'Access revoked.'
                        : 'Activate the membership before checking in.'}
                    </p>
                  ) : admitting ? (
                    <>
                      <p>
                        Confirm that <strong>{memberName(member)}</strong> is at the desk. A visit pass uses
                        one credit on the first visit of the Manila day.
                      </p>
                      <div className="actions">
                        <button
                          className="enroll"
                          disabled={busy}
                          onClick={() => {
                            setPage(0)
                            entry.mutate(target)
                          }}
                        >
                          {entry.isPending ? 'Checking in…' : 'Confirm check-in'}
                        </button>
                        <button disabled={busy} onClick={() => setAdmitting(false)}>
                          Cancel
                        </button>
                      </div>
                    </>
                  ) : (
                    <button className="enroll" onClick={() => setAdmitting(true)}>
                      Manual check-in
                    </button>
                  )}
                </div>
                <div className="actions">
                  <p>All visits · Manila time</p>
                  <button
                    disabled={busy || history.isFetching}
                    onClick={async () => {
                      const result = await history.refetch()
                      if (result.isSuccess) {
                        setAdmitting(false)
                        entry.reset()
                      }
                    }}
                  >
                    Refresh visits
                  </button>
                </div>
                <Visits entries={visits.entries} total={visits.total} page={page} setPage={setPage} />
              </>
            )}
          </>
        )
      )}
    </dialog>
  )
}
