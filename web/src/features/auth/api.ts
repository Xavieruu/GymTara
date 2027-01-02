import { supabase } from '../../lib/supabase'
import { staffAccess } from './access'

export function observeSession(update: (id: string | null) => void) {
  const { data } = supabase().auth.onAuthStateChange((_, session) => {
    update(session?.user.id ?? null)
  })
  return () => data.subscription.unsubscribe()
}

export async function signInWithPassword(email: string, password: string) {
  const { error } = await supabase().auth.signInWithPassword({ email, password })
  if (error) throw error
}

export async function setPassword(password: string) {
  const { error } = await supabase().auth.updateUser({ password })
  if (error) throw error
}

export async function sendCode(email: string) {
  const { error } = await supabase().auth.signInWithOtp({
    email, options: { shouldCreateUser: false },
  })
  // Don't identify whether the submitted address has an account.
  if (error && error.code !== 'otp_disabled' && error.code !== 'user_not_found') throw error
}

export async function verifyCode(email: string, token: string) {
  const { error } = await supabase().auth.verifyOtp({ email, token, type: 'email' })
  if (error) throw error
}

export async function loadStaffAccess(userId: string) {
  const { data, error } = await supabase().from('gym_staff')
    .select('user_id,role,gyms(name)').eq('user_id', userId).maybeSingle()
  if (error) throw error
  return staffAccess(userId, data)
}

export async function signOut() {
  const { error } = await supabase().auth.signOut({ scope: 'local' })
  if (error) throw error
}

export async function signInWithGoogle() {
  const { error } = await supabase().auth.signInWithOAuth({
    provider: 'google', options: { queryParams: { prompt: 'select_account' } },
  })
  if (error) throw error
}
