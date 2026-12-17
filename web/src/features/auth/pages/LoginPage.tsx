import { useState, type FormEvent } from 'react'
import { useLogin } from '../hooks/useSession'

const local = import.meta.env.DEV && import.meta.env.VITE_SUPABASE_URL === 'http://127.0.0.1:54321'

export default function LoginPage() {
  const [email, setEmail] = useState('')
  const [verifying, setVerifying] = useState(false)
  const login = useLogin()

  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (login.isPending) return
    const fields = new FormData(event.currentTarget)
    const address = email.trim()
    setEmail(address)
    login.mutate({ email: address, code: verifying ? String(fields.get('code')) : undefined }, {
      onSuccess: () => { if (!verifying) setVerifying(true) },
    })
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
          <p>{verifying
            ? <>Enter the six-digit code sent to <strong>{email}</strong>. It expires in 10 minutes.</>
            : 'Use the email linked to your staff or owner account to access your gym.'}</p>
          {verifying ? (
            <label key="code">Verification code
              <input autoFocus name="code" type="text" inputMode="numeric" autoComplete="one-time-code"
                pattern="[0-9]{6}" maxLength={6} placeholder="000000" required />
            </label>
          ) : (
            <label key="email">Email address
              <input type="email" name="email" autoComplete="email" required
                placeholder="you@example.com" value={email} readOnly={login.isPending}
                onChange={event => setEmail(event.target.value)} />
            </label>
          )}
          {login.isError && <p role="alert">{verifying
            ? 'Couldn’t verify the code. Check the digits or request a new code.'
            : 'Couldn’t send a code. Check your address and connection, then retry after 30 seconds.'}</p>}
          <button className="primary" disabled={login.isPending}>
            {login.isPending ? 'Please wait…' : verifying ? 'Verify and sign in' : 'Send sign-in code'}
            <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true"><path d="M3 12h17m-7-7 7 7-7 7"/></svg>
          </button>
          {verifying && (
            <button type="button" className="back" disabled={login.isPending}
              onClick={() => { login.reset(); setVerifying(false) }}>Change email or request another code</button>
          )}
          {local && <div className="local">
            <strong>Local demo</strong>
            {verifying ? <a href="http://127.0.0.1:54324" target="_blank" rel="noreferrer">Open test inbox ↗</a>
              : <button type="button" disabled={login.isPending}
                  onClick={() => setEmail('mika@gymtara.example')}>Use demo owner</button>}
          </div>}
        </form>
      </div>
    </main>
  )
}
