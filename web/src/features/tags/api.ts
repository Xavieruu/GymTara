import { supabase } from '../../lib/supabase'

export async function listTags() {
  const { data, error } = await supabase().from('nfc_tags')
    .select('id,gym_id,label,is_active,created_at').order('is_active', { ascending: false })
    .order('created_at', { ascending: false })
  if (error) throw error
  return data
}

export async function registerTag(label: string) {
  const { data, error } = await supabase().rpc('register_nfc_tag', { tag_label: label })
  if (error) throw error
  return data
}

export async function deactivateTag(id: string) {
  const { error } = await supabase().rpc('deactivate_nfc_tag', { target: id })
  if (error) throw error
}

export async function rotatingCode(target: string, signal: AbortSignal) {
  const { data, error } = await supabase().rpc('rotating_qr', {target}).abortSignal(signal)
  if (error || !data) throw new Error('Unable to refresh entrance code')
  return data
}
