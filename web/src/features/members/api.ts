import { supabase } from '../../lib/supabase'
import type { Member, Detail } from './member'

export async function members(): Promise<Member[]> {
  const { data, error } = await supabase().rpc('staff_members')
  if (error) throw error
  return data
}

export async function detail(target: string) {
  const { data, error } = await supabase().functions.invoke<Detail>('get-member-detail', { body: { target } })
  if (error || !data) throw error ?? new Error('Missing details')
  return data
}

export async function recordCash(body: {target: string, confirmation: string}) {
  const { data, error } = await supabase().functions.invoke<string>('staff-activate-membership', { body })
  if (error || !data) throw error ?? new Error('Missing receipt')
  return data
}
