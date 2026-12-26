import { onlineWrite } from '../../lib/onlineWrite'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { requests, reviewDeletion, accept, invitation, manageStaff, roster } from './api'

export function useStaff() {
  const cache = useQueryClient()
  const list = useQuery({ queryKey: ['staff-roster'], queryFn: roster, refetchInterval: 30_000 })
  const change = useMutation({
    ...onlineWrite,
    mutationFn: manageStaff,
    onSettled: () => cache.invalidateQueries({ queryKey: ['staff-roster'] }),
  })
  return { list, change }
}

export function useInvitation() {
  const cache = useQueryClient()
  const pending = useQuery({ queryKey: ['staff-invitation'], queryFn: invitation, retry: false })
  const join = useMutation({
    ...onlineWrite,
    mutationFn: accept,
    onSuccess: () => cache.invalidateQueries({ queryKey: ['staff-access'] }),
  })
  return { pending, join }
}

export function useDeletionReview() {
  const cache = useQueryClient()
  const queue = useQuery({ queryKey: ['deletion-requests'], queryFn: requests, refetchInterval: 30_000 })
  const review = useMutation({
    ...onlineWrite,
    mutationFn: reviewDeletion,
    onSettled: () => cache.invalidateQueries({ queryKey: ['deletion-requests'] }),
  })
  return { queue, review }
}
