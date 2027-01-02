import type { Database } from '../../types/database'

export type Plan = Database['public']['Tables']['membership_plans']['Row']
export type Draft = {
  name: string
  type: 'monthly' | 'per_visit'
  price: string
  visits: string
  active: boolean
}

const maxInt = 2_147_483_647

export function planFields(draft: Draft): Omit<Plan, 'id' | 'gym_id'> {
  const name = draft.name.trim()
  if (!name) throw new Error('Enter a plan name.')

  if ([...name].length > 80 || /\p{Cc}/u.test(name)) {
    throw new Error('Use a plan name of up to 80 characters without control characters.')
  }

  // Parse decimal digits independently to avoid rounding fractional centavos.
  const price = /^(\d+)(?:\.(\d{1,2}))?$/.exec(draft.price.trim())
  if (!price) throw new Error('Enter a price in pesos with up to two decimal places.')
  const centavos = Number(price[1]) * 100 + Number((price[2] ?? '').padEnd(2, '0'))
  if (centavos > maxInt) throw new Error('Price cannot exceed ₱21,474,836.47.')

  let visits = null
  if (draft.type === 'per_visit') {
    visits = Number(draft.visits)
    if (!/^\d+$/.test(draft.visits) || visits < 1 || visits > maxInt) {
      throw new Error('Visits must be a positive whole number up to 2,147,483,647.')
    }
  }
  return { name, type: draft.type, price_centavos: centavos, visits_included: visits, is_active: draft.active }
}

const pesos = new Intl.NumberFormat('en-PH', { style: 'currency', currency: 'PHP' })

export function pesoPrice(centavos: number) {
  return pesos.format(centavos / 100)
}
