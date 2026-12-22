import { supabase } from '../../lib/supabase'
import type { Database } from '../../types/database'

export type Entry = Database['public']['Functions']['staff_roster']['Returns'][number]

export async function roster() {
  const { data, error } = await supabase().rpc('staff_roster')
  if (error) throw error
  return data
}

export async function manageStaff(change: string | Entry) {
  const db = supabase()
  const { error } = typeof change === 'string'
    ? await db.rpc('invite_staff', { address: change.trim() })
    : await db.rpc('remove_staff_access', {
        entry: change.entry_id,
        granted_at: change.kind === 'staff' ? change.added_at : undefined,
      })
  if (!error) return
  if (error.code === '23505') throw new Error('An invitation is already pending for this email.')
  if (error.code === 'P0001') throw new Error('This account is already in use. Choose a separate staff email.')
  if (error.code === '22023') throw new Error('Enter a valid email address.')
  if (error.code === '42501') throw new Error('Access changed. Refresh the page and check the staff list.')
  throw new Error('Could not update staff access. Check the list before retrying.')
}

export async function invitation() {
  const { data, error } = await supabase().rpc('my_staff_invitation')
  if (error) throw error
  return data
}

export async function accept(invitation: string) {
  const { error } = await supabase().rpc('accept_staff_invitation', { invitation })
  if (error) throw error
}

export async function requests() {
  const { data, error } = await supabase().rpc('deletion_requests')
  if (error) throw error
  return data
}

export async function reviewDeletion(decision: { target: string, approve: boolean }) {
  const { error } = await supabase().rpc('review_deletion', decision)
  if (error) throw error
}
