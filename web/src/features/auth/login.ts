export type LoginMode = 'password' | 'email' | 'code'

export function loginError(error: unknown, mode: LoginMode): string {
  const { code, status, name } = (error ?? {}) as { code?: string, status?: number, name?: string }
  if (code === 'over_email_send_rate_limit') {
    return 'The email sending limit has been reached. Sign in with your password or request an email later.'
  }
  if (status === 429 || code === 'over_request_rate_limit') {
    return 'Too many attempts. Wait before trying again.'
  }
  if (code === 'invalid_credentials') return 'Incorrect email or password. Check both and try again.'
  if (code === 'email_not_confirmed') return 'Confirm your email using the link in your inbox, then sign in.'
  if (code === 'otp_expired') return 'This code is invalid or expired. Request a new sign-in email.'
  if (name === 'AuthRetryableFetchError' || status === 0) {
    return 'Couldn’t reach the sign-in service. Check your connection and try again.'
  }
  if (mode === 'code') return 'Couldn’t verify the code. Check the digits or request a new email.'
  if (mode === 'email') return 'Couldn’t send the email. Try signing in with your password.'
  return 'Couldn’t sign in. Please try again later.'
}

export function passwordProblem(password: string, confirmation: string) {
  if (password.length < 8 || !password.trim()) return 'Choose a password with at least 8 characters.'
  if (password !== confirmation) return 'Passwords don’t match. Enter the same password in both fields.'
  return ''
}

export function passwordError(error: unknown) {
  const { code, status } = (error ?? {}) as { code?: string, status?: number }
  if (code === 'same_password') return 'Choose a password different from your current one.'
  if (code === 'weak_password') return 'Choose a stronger password with a mix of letters, numbers and symbols.'
  if (code === 'reauthentication_needed' || status === 401) {
    return 'Sign out and sign back in using the email link or code, then set your password again.'
  }
  if (status === 429) return 'Too many attempts. Wait before trying again.'
  return 'Couldn’t confirm the password change. Check your connection. You can still sign in by email.'
}
