import { supabase } from '../../lib/supabase'

export async function recentAttendance() {
  const { data, error } = await supabase().from('check_ins')
    .select('id,checked_in_at,source,counts_as_visit')
    .order('checked_in_at', { ascending: false }).limit(10)
  if (error) throw error
  return data
}
