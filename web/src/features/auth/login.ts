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
