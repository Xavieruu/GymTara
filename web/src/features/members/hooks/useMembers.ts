import { onlineWrite } from '../../../lib/onlineWrite'
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import { members, detail, recordCash, visitHistory, manage, manualEntry } from '../api'

export function useMembers() {
  return useQuery({ queryKey: ['members'], queryFn: members, retry: false, refetchInterval: 30000 })
}

export function useDetail(id: string) {
  // Only explicit opens and refreshes should create detail audits.
  return useQuery({
    queryKey: ['member', id],
    queryFn: () => detail(id),
    gcTime: 0,
    retry: false,
    refetchOnWindowFocus: false,
    refetchOnReconnect: false,
  })
}

export function useCash() {
  const cache = useQueryClient()
  return useMutation({
    ...onlineWrite,
    mutationFn: recordCash,
    onSuccess: async (_, { target }) => {
      await Promise.all([
        cache.invalidateQueries({ queryKey: ['member', target] }),
        cache.invalidateQueries({ queryKey: ['members'] }),
      ])
    },
  })
}

export function useHistory(target: string, page: number, enabled: boolean) {
  return useQuery({
    queryKey: ['member-attendance', target, page],
    queryFn: () => visitHistory(target, page),
    enabled,
    gcTime: 0,
    retry: false,
    refetchOnWindowFocus: false,
    refetchOnReconnect: false,
  })
}

export function useManage() {
  const cache = useQueryClient()
  return useMutation({
    ...onlineWrite,
    mutationFn: manage,
    onSuccess: () =>
      Promise.all(['members', 'attendance'].map((key) => cache.invalidateQueries({ queryKey: [key] }))),
  })
}

export function useManualEntry() {
  const cache = useQueryClient()
  return useMutation({
    ...onlineWrite,
    mutationFn: manualEntry,
    // A lost response may still mean the entry was committed.
    onSettled: (_, __, target) =>
      Promise.all(
        [['member', target], ['member-attendance', target], ['members'], ['attendance']].map((queryKey) =>
          cache.invalidateQueries({ queryKey }),
        ),
      ),
  })
}
