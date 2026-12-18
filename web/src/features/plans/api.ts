import { supabase } from '../../lib/supabase'
import { planFields, type Draft, type Plan } from './plan'

export async function listPlans() {
  const { data, error } = await supabase().from('membership_plans').select('*')
    .order('is_active', { ascending: false }).order('type').order('price_centavos').order('name')
  if (error) throw error
  return data
}

export type Change =
  | { action: 'create', draft: Draft }
  | { action: 'edit', plan: Plan, draft: Draft }
  | { action: 'delete', plan: Plan }

export async function changePlan(change: Change) {
  const db = supabase()
  const plans = db.from('membership_plans')
  const query = async () => {
    if (change.action === 'delete') return plans.delete().eq('id', change.plan.id).select('id').single()
    const { type, ...values } = planFields(change.draft)
    if (change.action === 'edit') {
      return plans.update(values).eq('id', change.plan.id).select('id').single()
    }
    // The installation has one gym. Never take its ID from a form or URL.
    const { data, error } = await db.from('gyms').select('id').single()
    if (error) throw new Error('Could not load the gym. Check your access and try again.')
    return plans.insert({ gym_id: data.id, type, ...values }).select('id').single()
  }
  const { error } = await query()
  if (!error) return
  if (error.code === '23503' && change.action === 'delete') {
    throw new Error('This plan has memberships. Edit it and turn off “Available to members” instead.')
  }
  if (error.code === '42501' || error.code === 'PGRST116') {
    throw new Error('The plan or your access has changed. Refresh and try again.')
  }
  throw new Error('Could not confirm the change. Refresh the list before retrying.')
}
