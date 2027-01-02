import { supabase } from '../../lib/supabase'
import type { Member, Detail, Visit, EntryResult } from './member'

export async function members(): Promise<Member[]> {
  // Preserve directory-wide search if archived records exceed the REST row cap.
  const rows: Member[] = []
  const size = 500
  for (;;) {
    const { data, error } = await supabase().rpc('staff_members')
      .range(rows.length, rows.length + size - 1)
    if (error) throw error
    rows.push(...data)
    if (data.length < size) return rows
  }
}

export async function detail(target: string) {
  const { data, error } = await supabase().functions.invoke<Detail>('get-member-detail', { body: { target } })
  if (error || !data) throw error ?? new Error('Missing details')
  return data
}

export async function recordCash(body: { target: string; confirmation: string }) {
  const { data, error } = await supabase().functions.invoke<string>('staff-activate-membership', { body })
  if (error || !data) throw error ?? new Error('Missing receipt')
  return data
}

export async function visitHistory(target: string, page: number) {
  const { data, error } = await supabase().rpc('member_attendance', { target, page_number: page })
  if (error) throw error
  return data as { total: number; days: number; latest: string | null; archived: boolean; entries: Visit[] }
}

type Change =
  | { action_name: 'create'; handle: string; display_name?: string }
  | { action_name: 'edit'; target: string; display_name: string }
  | { action_name: 'restore' | 'archive'; target: string }

export async function manage(change: Change) {
  const { data, error } = await supabase().rpc('manage_member', change)
  if (error) throw error
  return data
}

export async function manualEntry(target: string) {
  const { data, error } = await supabase().rpc('manual_check_in', { target })
  if (error || !data) throw error ?? new Error('Missing check-in result')
  return data as EntryResult
}
