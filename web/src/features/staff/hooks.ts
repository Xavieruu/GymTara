import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { accept, invitation, manageStaff, roster } from './api'

export function useStaff() {
  const cache = useQueryClient()
  const list = useQuery({ queryKey: ['staff-roster'], queryFn: roster, refetchInterval: 30_000 })
  const change = useMutation({
    mutationFn: manageStaff,
    onSettled: () => cache.invalidateQueries({ queryKey: ['staff-roster'] }),
  })
  return { list, change }
}

export function useInvitation() {
  const cache = useQueryClient()
  const pending = useQuery({ queryKey: ['staff-invitation'], queryFn: invitation, retry: false })
  const join = useMutation({
    mutationFn: accept,
    onSuccess: () => cache.invalidateQueries({ queryKey: ['staff-access'] }),
  })
  return { pending, join }
}
