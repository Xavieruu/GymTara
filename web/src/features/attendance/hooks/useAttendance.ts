import { useQuery } from '@tanstack/react-query'
import { recentAttendance } from '../api'

export function useAttendance() {
  return useQuery({
    queryKey: ['attendance'],
    queryFn: recentAttendance,
    retry: false,
  })
}
