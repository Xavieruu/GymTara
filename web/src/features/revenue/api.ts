import { supabase } from '../../lib/supabase'
import { summarize } from './report'

export async function revenue(year: number) {
  const { data, error } = await supabase().rpc('sandbox_revenue', {report_year:year})
  if (error) throw error
  return summarize(data)
}
