import type { Database } from '../../types/database'

type Tables = Database['public']['Tables']
type Assignment = Pick<Tables['gym_staff']['Row'], 'gym_id' | 'user_id' | 'role'> & {
  gyms: Pick<Tables['gyms']['Row'], 'name'> | null
}
export type StaffGym = { id: string, name: string, role: 'staff' | 'owner' }

export function staffAccess(userId: string, rows: Assignment[]): StaffGym[] {
  const gyms: StaffGym[] = []
  for (const { user_id, gym_id, role, gyms: gym } of rows) {
    if (user_id === userId && gym && (role === 'owner' || role === 'staff')) {
      gyms.push({ id: gym_id, name: gym.name, role })
    }
  }
  return gyms
}
