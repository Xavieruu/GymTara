import { useEffect, useRef, useState, type FormEvent } from 'react'
import { useChangePlan } from '../hooks/usePlans'
import type { Draft, Plan } from '../plan'

type Props = {
  plan: Plan | null
  close: (message?: string) => void
}

export default function PlanDialog({ plan, close }: Props) {
  const dialog = useRef<HTMLDialogElement>(null)
  const [deleting, setDeleting] = useState(false)
  const [type, setType] = useState<Draft['type']>(plan?.type === 'per_visit' ? 'per_visit' : 'monthly')
  const save = useChangePlan()

  useEffect(() => {
    const el = dialog.current!
    el.showModal()
    return () => el.close()
  }, [])

  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (save.isPending || deleting) return
    const fields = new FormData(event.currentTarget)
    const draft = {
      name: String(fields.get('name')), type, price: String(fields.get('price')),
      visits: String(fields.get('visits') ?? ''), active: fields.has('active'),
    }
    save.mutate(plan ? { action: 'edit', plan, draft } : { action: 'create', draft }, {
      onSuccess: () => close(plan ? 'Plan updated.' : 'Plan created.'),
    })
  }

  return (
    <dialog ref={dialog} className="plan-dialog" aria-labelledby="plan-title"
      onCancel={event => { event.preventDefault(); if (!save.isPending) close() }}>
      <form onSubmit={submit}>
        <div className="section-heading">
          <h2 id="plan-title">{deleting ? 'Delete plan?' : plan ? 'Edit plan' : 'New plan'}</h2>
          <button type="button" className="dismiss" aria-label="Close" disabled={save.isPending}
            onClick={() => close()}>×</button>
        </div>
        <fieldset hidden={deleting} disabled={deleting || save.isPending}>
          <label>Plan name
            <input name="name" required defaultValue={plan?.name} placeholder="Monthly Unlimited" />
          </label>
          <label>Plan type
            <select value={type} disabled={!!plan}
              onChange={event => setType(event.target.value === 'monthly' ? 'monthly' : 'per_visit')}>
              <option value="monthly">Monthly</option>
              <option value="per_visit">Visit pass</option>
            </select>
          </label>
          {type === 'per_visit' && <label>Visits included
            <input name="visits" inputMode="numeric" required defaultValue={plan?.visits_included ?? ''} />
          </label>}
          <label>Price (₱)
            <input name="price" inputMode="decimal" required placeholder="0.00"
              defaultValue={plan ? (plan.price_centavos / 100).toFixed(2) : ''} />
          </label>
          <label className="availability">
            <input name="active" type="checkbox" defaultChecked={plan?.is_active ?? true} />
            Available to members
          </label>
        </fieldset>
        {deleting && <p>Delete <strong>{plan?.name}</strong> permanently? Plans linked to memberships are protected.</p>}
        {save.isError && <p role="alert">{save.error.message}</p>}
        <div className="dialog-actions">
          {deleting && plan ? <>
            <button type="button" disabled={save.isPending} onClick={() => { save.reset(); setDeleting(false) }}>Cancel</button>
            <button type="button" className="primary danger" disabled={save.isPending}
              onClick={() => save.mutate({ action: 'delete', plan }, { onSuccess: () => close('Plan deleted.') })}>
              {save.isPending ? 'Deleting…' : 'Delete plan'}
            </button>
          </> : <>
            {plan && <button type="button" className="remove" disabled={save.isPending}
              onClick={() => { save.reset(); setDeleting(true) }}>Delete</button>}
            <button className="primary" disabled={save.isPending}>
              {save.isPending ? 'Saving…' : plan ? 'Save changes' : 'Create plan'}
            </button>
          </>}
        </div>
      </form>
    </dialog>
  )
}
