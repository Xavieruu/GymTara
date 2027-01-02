import { usePasswordChange } from '../hooks/useSession'

export default function PasswordForm() {
  const { submit, pending, saved, error } = usePasswordChange()
  if (saved) return <p role="status">Password saved. Use it next time you sign in.</p>
  return (
    <details className="password-settings">
      <summary>Set a new password</summary>
      <form onSubmit={event => {
        event.preventDefault()
        void submit(new FormData(event.currentTarget))
      }}>
        <label>New password (at least 8 characters)
          <input type="password" name="password" autoComplete="new-password"
            minLength={8} required readOnly={pending} />
        </label>
        <label>Confirm new password
          <input type="password" name="confirmation" autoComplete="new-password"
            minLength={8} required readOnly={pending} />
        </label>
        {error && <p role="alert">{error}</p>}
        <button className="primary" disabled={pending}>{pending ? 'Saving…' : 'Save password'}</button>
      </form>
    </details>
  )
}
