import { useQuery } from '@tanstack/react-query'
import { recentAttendance } from '../api'

export function useAttendance(gymId: string) {
  return useQuery({
    queryKey: ['attendance', gymId],
    queryFn: () => recentAttendance(gymId),
    retry: false,
  })
}
