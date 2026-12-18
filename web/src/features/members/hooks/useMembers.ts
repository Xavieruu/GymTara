import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import { members, detail, recordCash } from '../api'

export function useMembers() {
  return useQuery({ queryKey: ['members'], queryFn: members, retry: false, refetchInterval: 30000 })
}

export function useDetail(id: string) {
  // Only explicit opens and refreshes should create detail audits.
  return useQuery({
    queryKey: ['member', id], queryFn: () => detail(id), gcTime: 0, retry: false,
    refetchOnWindowFocus: false, refetchOnReconnect: false,
  })
}

export function useCash() {
  const cache = useQueryClient()
  return useMutation({
    mutationFn: recordCash, retry: false, gcTime: 0,
    onSuccess: async (_, {target}) => {
      await Promise.all([
        cache.invalidateQueries({ queryKey: ['member', target] }),
        cache.invalidateQueries({ queryKey: ['members'] }),
      ])
    },
  })
}
