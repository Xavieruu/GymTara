import { useEffect, useState } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { loadStaffAccess, observeSession, sendCode, signOut, verifyCode } from '../api'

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
  return useMutation({
    mutationFn: ({ email, code }: { email: string, code?: string }) =>
      code ? verifyCode(email, code) : sendCode(email),
    gcTime: 0,
  })
}

export function useLogout() {
  return useMutation({ mutationFn: signOut })
}
