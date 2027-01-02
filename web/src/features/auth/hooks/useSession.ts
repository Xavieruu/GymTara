import { localLogout, onlineWrite } from '../../../lib/onlineWrite'
import { useEffect, useState } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { loadStaffAccess, observeSession, setPassword, sendCode, signInWithGoogle, signInWithPassword, signOut, verifyCode } from '../api'
import { loginError, passwordError, passwordProblem, type LoginMode } from '../login'

export function useSession() {
  const [id, setId] = useState<string | null>()
  const cache = useQueryClient()
  useEffect(() => {
    let previous: string | null | undefined
    return observeSession(next => {
      if (next !== previous) {
        cache.clear()
        previous = next
        setId(next)
      }
    })
  }, [cache])
  const access = useQuery({
    queryKey: ['staff-access', id],
    enabled: Boolean(id),
    queryFn: () => loadStaffAccess(id!),
    retry: false,
    refetchInterval: 60_000,
  })
  return { id, access }
}

export function useLogin() {
  // Keep credentials out of the shared mutation cache and offline retry queue.
  const [isPending, setPending] = useState(false)
  const [error, setError] = useState('')

  async function submit(mode: LoginMode, email: string, fields: FormData) {
    setPending(true)
    setError('')
    try {
      if (mode === 'password') await signInWithPassword(email, String(fields.get('password')))
      else if (mode === 'code') await verifyCode(email, String(fields.get('code')))
      else await sendCode(email)
      return true
    } catch (err) {
      setError(loginError(err, mode))
      return false
    } finally {
      setPending(false)
    }
  }

  return { submit, isPending, error, reset: () => setError('') }
}

export function useGoogleLogin() {
  return useMutation({ ...onlineWrite, mutationFn: signInWithGoogle })
}

export function useLogout() {
  return useMutation({ ...localLogout, mutationFn: signOut })
}

export function usePasswordChange() {
  const [pending, setPending] = useState(false)
  const [error, setError] = useState('')
  const [saved, setSaved] = useState(false)

  async function submit(fields: FormData) {
    if (pending) return
    const password = String(fields.get('password') ?? '')
    const problem = passwordProblem(password, String(fields.get('confirmation') ?? ''))
    setError(problem)
    if (problem) return
    setPending(true)
    try {
      await setPassword(password)
      setSaved(true)
    } catch (err) {
      setError(passwordError(err))
    } finally {
      setPending(false)
    }
  }

  return { submit, pending, error, saved }
}
