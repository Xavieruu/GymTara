import { useEffect, useRef, useState } from 'react'
import { pesoPrice } from '../../plans/plan'
import { useCash, useDetail } from '../hooks/useMembers'
import { memberName, memberCode, manilaDate, type Member } from '../member'

export default function MemberDialog({member, close}: {member: Member, close: () => void}) {
  const dialog = useRef<HTMLDialogElement>(null)
  const [confirming, setConfirming] = useState(false)
  const target = member.membership_id
  const detail = useDetail(target)
  const cash = useCash()
  const info = detail.data
  const quote = info?.quote

  useEffect(() => {
    const el = dialog.current!
    el.showModal()
    return () => el.close()
  }, [])

  return (
    <dialog ref={dialog} className="member-dialog" aria-labelledby="member-name"
      onCancel={event => {event.preventDefault(); if (!cash.isPending) close()}}>
      <div className="section-heading">
        <div><h2 id="member-name">{memberName(member)}</h2>
          <p>{member.username && member.full_name && member.full_name + ' · '}#{memberCode(target)} · {info?.email}</p></div>
        <button disabled={cash.isPending} onClick={close}>Close</button>
      </div>
      {cash.isSuccess && <p className="cash-success" role="status">Cash recorded · Receipt #{cash.data.slice(-8).toUpperCase()}</p>}
      {detail.isPending ? <p role="status">Loading membership…</p>
        : detail.isError ? <p role="alert">Couldn’t load membership. <button onClick={() => detail.refetch()}>Retry</button></p>
        : info && <>
          <div className="cash-ticket">
            <strong>{info.plan || 'No plan selected'}</strong>
            <p>{info.status === 'revoked' ? 'Access revoked'
              : info.expiry ? 'Valid through ' + manilaDate(info.expiry)
              : info.visits != null ? info.visits + ' visits left' : 'Pending activation'}</p>
            {quote && info.amount != null && !cash.isSuccess && <>
              <div className="cash-price"><span>Cash due</span><strong>{pesoPrice(info.amount)}</strong></div>
              <p>{info.new_expiry ? 'Paid through ' + manilaDate(info.new_expiry)
                : 'Add ' + info.added_visits + ' visits · ' + info.new_visits + ' total'}</p>
            </>}
          </div>
          {cash.isError ? <div role="alert">Payment unconfirmed. Check payment history before trying again.
            <button className="primary" onClick={() => {
              setConfirming(false)
              cash.reset()
              detail.refetch()
            }}>Reload history</button></div>
            : cash.isSuccess ? <button className="primary" onClick={close}>Done</button>
            : info.reason ? <p className="cash-reason">{info.reason}</p>
            : quote && info.amount != null && (confirming
              ? <div className="cash-confirm">
                  <p>Confirm only after receiving cash from this member. This will update their access immediately.</p>
                  <button className="primary" disabled={cash.isPending || detail.isFetching}
                    onClick={() => cash.mutate({target, confirmation: quote})}>
                    {cash.isPending ? 'Recording…' : 'Confirm ' + pesoPrice(info.amount) + ' received'}
                  </button>
                  <button className="back" disabled={cash.isPending} onClick={() => setConfirming(false)}>Cancel</button>
                </div>
              : <button className="primary" disabled={detail.isFetching} onClick={() => setConfirming(true)}>Record cash payment</button>)}
          <h3>Payment history</h3>
          {!info.payments.length && <p>No payments yet.</p>}
          <ul>{info.payments.map(payment => (
            <li key={payment.id}>
              <div><strong>{payment.provider === 'cash' ? 'Cash' : 'PayMongo'} · {payment.status}</strong>
                <p>{payment.paid_at && manilaDate(payment.paid_at) + ' · '}#{payment.id.slice(-8).toUpperCase()}</p></div>
              <strong>{pesoPrice(payment.amount)}</strong>
            </li>
          ))}</ul>
        </>}
    </dialog>
  )
}
