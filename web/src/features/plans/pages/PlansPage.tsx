import { InfoHeading } from '../../../app/Controls'
import { useState } from 'react'
import { usePlans } from '../hooks/usePlans'
import { pesoPrice, type Plan } from '../plan'
import PlanDialog from '../components/PlanDialog'
import '../plans.css'

export default function PlansPage({ owner }: { owner: boolean }) {
  const plans = usePlans()
  const [editor, setEditor] = useState<{ plan: Plan | null }>()
  const [notice, setNotice] = useState('')
  function open(plan: Plan | null) {
    setNotice('')
    setEditor({ plan })
  }

  return (
    <section className="panel plans">
      <div className="section-heading">
        <InfoHeading title="Membership plans">Members can choose active plans. Only the gym owner can change plans.</InfoHeading>
        {owner && <button className="primary" onClick={() => open(null)}>+ New plan</button>}
      </div>
      {notice && <p role="status">{notice}</p>}
      {plans.isPending ? <p role="status">Loading plans…</p>
        : plans.isError ? <p role="alert">Couldn’t load plans. <button onClick={() => plans.refetch()}>Retry</button></p>
        : !plans.data.length ? <p>No plans yet.</p>
        : <ul>{plans.data.map(plan => (
          <li key={plan.id}>
            <div className="plan-details">
              <strong>{plan.name}</strong>
              <p>{plan.type === 'monthly' ? 'Monthly · Unlimited visits' :
                `Visit pass · ${plan.visits_included} ${plan.visits_included === 1 ? 'visit' : 'visits'}`}</p>
            </div>
            <span className="price">{pesoPrice(plan.price_centavos)}</span>
            <span className={plan.is_active ? 'status active' : 'status'}>{plan.is_active ? 'Active' : 'Inactive'}</span>
            {owner && <button onClick={() => open(plan)} aria-label={'Edit ' + plan.name}>Edit</button>}
          </li>
        ))}</ul>}
      {owner && editor && <PlanDialog plan={editor.plan} close={message => {
        setEditor(undefined)
        setNotice(message ?? '')
      }} />}
    </section>
  )
}
