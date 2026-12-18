import { useEffect } from 'react'
import { useQuery, useQueryClient } from '@tanstack/react-query'
import { attendanceReport, observeAttendance } from '../api'

import type { Period } from '../report'

const queryKey = ['attendance']
export function useAttendance(period: Period, anchor: string, page: number) {
  const cache = useQueryClient()
  useEffect(
    () =>
      observeAttendance(() => {
        void cache.invalidateQueries({ queryKey })
      }),
    [cache],
  )
  return useQuery({
    queryKey: [...queryKey, period, anchor, page],
    queryFn: () => attendanceReport(period, anchor, page),
    retry: false,
    refetchInterval: 30000,
  })
}
