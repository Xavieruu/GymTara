import { supabase } from '../../lib/supabase'

import type { Member, Visit } from '../members/member'
import type { Period } from './report'

type Report = {
  total: number
  people: number
  billable: number
  buckets: Record<number, number>
  entries: (Visit & Omit<Member, 'last_visit'>)[]
}

export async function attendanceReport(period: Period, anchor: string, page: number, signal: AbortSignal) {
  const { data, error } = await supabase().rpc('attendance_report', { period, anchor, page_number: page })
    .abortSignal(signal)
  if (error) throw error
  return data as Report
}

export function observeAttendance(refresh: () => void) {
  const client = supabase()
  const channel = client
    .channel('staff-attendance')
    .on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'check_ins' }, refresh)
    .subscribe((status) => {
      if (status === 'SUBSCRIBED') refresh()
    })
  return () => {
    void client.removeChannel(channel)
  }
}
