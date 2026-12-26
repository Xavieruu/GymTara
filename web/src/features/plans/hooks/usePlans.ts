import { onlineWrite } from '../../../lib/onlineWrite'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { changePlan, listPlans } from '../api'

const queryKey = ['membership-plans']

export function usePlans() {
  return useQuery({ queryKey, queryFn: listPlans, retry: false })
}

export function useChangePlan() {
  const cache = useQueryClient()
  return useMutation({
    ...onlineWrite,
    mutationFn: changePlan,
    onSuccess: () => cache.invalidateQueries({ queryKey }),
  })
}
