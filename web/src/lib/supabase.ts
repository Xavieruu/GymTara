import { createClient } from '@supabase/supabase-js'
import type { Database } from '../types/database'

const url = import.meta.env.VITE_SUPABASE_URL
const key = import.meta.env.VITE_SUPABASE_ANON_KEY
const client = url && key ? createClient<Database>(url, key, {
  auth: { detectSessionInUrl: url.startsWith('https://'), storage: window.sessionStorage },
}) : null

export const configured = Boolean(client)
export function supabase() {
  if (!client) throw new Error('Missing Supabase configuration')
  return client
}
