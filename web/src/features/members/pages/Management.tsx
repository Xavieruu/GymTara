import { useEffect, useRef, useState } from 'react'
import { useManage } from '../hooks/useMembers'
import type { Member } from '../member'

export function AddMember({ close }: { close: () => void }) {
  const dialog = useRef<HTMLDialogElement>(null)
  const save = useManage()
  useEffect(() => {
    const el = dialog.current!
    el.showModal()
    return () => el.close()
  }, [])
  return (
    <dialog
      className="member-dialog"
      ref={dialog}
      aria-labelledby="enroll"
      onCancel={(event) => {
        event.preventDefault()
        if (!save.isPending) close()
      }}
    >
      <div className="section-heading">
        <h2 id="enroll">Add member</h2>
        <button disabled={save.isPending} onClick={close}>
          Cancel
        </button>
      </div>
      <p>
        Enter the username from a verified GymTara profile. New members start pending and choose their plan on
        mobile.
      </p>
      <form
        onSubmit={(event) => {
          event.preventDefault()
          const fields = new FormData(event.currentTarget)
          save.mutate(
            {
              action_name: 'create',
              handle: String(fields.get('username')).trim(),
              display_name: String(fields.get('name')).trim(),
            },
            { onSuccess: close },
          )
        }}
      >
        <label>
          Username
          <input name="username" required placeholder="@username" autoComplete="off" />
        </label>
        <label>
          Full name (optional)
          <input name="name" maxLength={80} />
        </label>
        {save.isError && (
          <p role="alert">
            Couldn’t enroll. Check the username, verification and whether this member is already listed.
          </p>
        )}
        <button disabled={save.isPending} className="primary">
          Enroll member
        </button>
      </form>
    </dialog>
  )
}

export function Management({
  member,
  archived,
  revoked,
  save,
  close,
}: {
  member: Member
  archived: boolean
  revoked: boolean
  save: ReturnType<typeof useManage>
  close: () => void
}) {
  const [confirm, setConfirm] = useState(false)
  const [name, setName] = useState(member.full_name ?? '')
  const target = member.membership_id
  const action = archived ? 'Restore' : 'Archive'
  return (
    <>
      <form
        onSubmit={(event) => {
          event.preventDefault()
          save.mutate({ target, action_name: 'edit', display_name: name.trim() }, { onSuccess: close })
        }}
      >
        <label>
          Full name
          <input required value={name} maxLength={80} onChange={(e) => setName(e.target.value)} />
        </label>
        <p>This changes the name on the member’s mobile profile. Their username stays the same.</p>
        <button
          className="primary"
          disabled={save.isPending || !name.trim() || name.trim() === member.full_name}
        >
          Save name
        </button>
      </form>
      {(!revoked || archived) && (
        <>
          <h3>{action} membership</h3>
          <p>
            {archived
              ? 'Return to the previous membership status. Expiry dates and visit balances still apply.'
              : 'Stops gym access and keeps the account, check-ins and payments. You can restore access later.'}
          </p>
          {!confirm ? (
            <button className={archived ? '' : 'danger'} onClick={() => setConfirm(true)}>
              {action} member
            </button>
          ) : (
            <div className="actions">
              <button
                disabled={save.isPending}
                className={archived ? '' : 'danger'}
                onClick={() =>
                  save.mutate({ target, action_name: archived ? 'restore' : 'archive' }, { onSuccess: close })
                }
              >
                Confirm {action.toLowerCase()}
              </button>
              <button disabled={save.isPending} onClick={() => setConfirm(false)}>
                Cancel
              </button>
            </div>
          )}
        </>
      )}
      {save.isError && (
        <p role="alert">
          Couldn’t update membership. Check for pending payments and refresh the member record.
        </p>
      )}
    </>
  )
}
