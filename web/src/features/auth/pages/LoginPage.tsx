import { useState, type FormEvent } from 'react'
import type { LoginMode } from '../login'
import { useGoogleLogin, useLogin } from '../hooks/useSession'

const local = import.meta.env.DEV && import.meta.env.VITE_SUPABASE_URL === 'http://127.0.0.1:54321'

export default function LoginPage() {
  const [email, setEmail] = useState('')
  const [mode, setMode] = useState<LoginMode>('password')
  const verifying = mode === 'code'
  const login = useLogin()
  const google = useGoogleLogin()

  function switchMode(next: LoginMode) {
    login.reset()
    setMode(next)
  }

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (login.isPending) return
    const fields = new FormData(event.currentTarget)
    const address = email.trim()
    setEmail(address)
    if (await login.submit(mode, address, fields) && mode === 'email') switchMode('code')
  }

  return (
    <main className="login">
      <aside className="poster" aria-label="GymTara">
        <div className="brand"><img src="/mark.svg" alt="" />GymTara</div>
        <img className="plate" src="/plate.svg" alt="" />
        <div className="poster-caption">Gym management</div>
      </aside>
      <div className="form-wrap">
        <form onSubmit={submit}>
          <h1>{verifying ? 'Check your email' : 'Staff sign in'}</h1>
          {(verifying || mode !== 'password') && <p>{verifying
            ? <>Open the sign-in link sent to <strong>{email}</strong>. If you received a code instead, enter it below within 10 minutes.</>
            : 'We’ll email a sign-in link or code to your staff or owner account. After signing in, open Settings to set a new password.'}</p>}
          {verifying ? (
            <label key="code">Verification code
              <input autoFocus name="code" type="text" inputMode="numeric" autoComplete="one-time-code"
                pattern="[0-9]{6}" maxLength={6} readOnly={login.isPending} placeholder="000000" required />
            </label>
          ) : (
            <label key="email">Email address
              <input type="email" name="email" autoComplete="email" required
                placeholder="you@example.com" value={email} readOnly={login.isPending}
                onChange={event => setEmail(event.target.value)} />
            </label>
          )}
          {mode === 'password' && (
            <label>Password
              <input type="password" name="password" autoComplete="current-password"
                required readOnly={login.isPending} />
            </label>
          )}
          {login.error && <p role="alert">{login.error}</p>}
          <button className="primary" disabled={login.isPending}>
            {login.isPending ? 'Please wait…' : verifying ? 'Verify and sign in' : mode === 'password' ? 'Sign in' : 'Send sign-in email'}
            <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true"><path d="M3 12h17m-7-7 7 7-7 7"/></svg>
          </button>
          {!local && mode === 'password' && <>
            <button className="back" type="button" disabled={google.isPending || login.isPending}
              onClick={() => google.mutate()}>Continue with Google</button>
            {google.isError && <p role="alert">Couldn’t start Google sign-in. Try again.</p>}
          </>}
          <button type="button" className="back" disabled={login.isPending}
            onClick={() => switchMode(mode === 'password' ? 'email' : 'password')}>
            {mode === 'password' ? 'Forgot password? Use an email link or code' : 'Sign in with password'}
          </button>
          {verifying && (
            <button type="button" className="back" disabled={login.isPending}
              onClick={() => switchMode('email')}>Change email or resend</button>
          )}
          {local && <div className="local">
            <strong>Local demo</strong>
            {verifying ? <a href="http://127.0.0.1:54324" target="_blank" rel="noreferrer">Open test inbox ↗</a>
              : <button type="button" disabled={login.isPending}
                  onClick={() => { setEmail('mika@gymtara.example'); switchMode('email') }}>Use demo owner</button>}
          </div>}
        </form>
      </div>
    </main>
  )
}
