import type { Database } from '../../types/database'

type Tables = Database['public']['Tables']
type Assignment = Pick<Tables['gym_staff']['Row'], 'user_id' | 'role'> & {
  gyms: Pick<Tables['gyms']['Row'], 'name'> | null
}
export type StaffGym = { name: string, role: 'staff' | 'owner' }

export function staffAccess(userId: string, row: Assignment | null): StaffGym | null {
  if (!row?.gyms || row.user_id !== userId) return null
  const { role, gyms } = row
  if (role !== 'owner' && role !== 'staff') return null
  return { name: gyms.name, role }
}
