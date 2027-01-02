import { useEffect } from 'react'
import { useQuery, useQueryClient } from '@tanstack/react-query'
import { attendanceReport, observeAttendance } from '../api'

import { batchAttendance } from '../refresh'
import { range, today, type Period } from '../report'

const queryKey = ['attendance']
export function useAttendance(period: Period, anchor: string, page: number) {
  const cache = useQueryClient()
  const live = range(period, anchor).next > today()
  useEffect(() => {
    if (!live) return
    const batch = batchAttendance(() => cache.invalidateQueries({ queryKey }))
    const unsubscribe = observeAttendance(batch.schedule)
    return () => {
      batch.stop()
      unsubscribe()
    }
  }, [cache, live])
  return useQuery({
    queryKey: [...queryKey, period, anchor, page],
    queryFn: ({ signal }) => attendanceReport(period, anchor, page, signal),
    retry: false,
    refetchInterval: live ? 30000 : false,
  })
}
