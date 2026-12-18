export type Member = {
  membership_id: string
  full_name: string | null
  username: string | null
  status: string
  last_visit: string | null
}

export type Detail = {
  email: string
  plan: string | null
  status: string
  amount: number | null
  visits: number | null
  expiry: string | null
  new_expiry: string | null
  new_visits: number | null
  added_visits: number | null
  quote: string | null
  reason: string | null
  payments: {id: string, amount: number, status: string, provider: string, paid_at: string | null}[]
}

export function memberCode(id: string) {
  return (id.slice(0, 4) + id.slice(-4)).toUpperCase()
}

export function memberName(member: Member) {
  return member.username ? '@' + member.username : member.full_name || 'Member'
}

export function matchesMember(member: Member, search: string, status: string) {
  const term = search.trim().toLowerCase()
  if (status !== 'all' && member.status !== status) return false
  const handle = member.username?.toLowerCase()
  if (term.startsWith('@')) return !!handle && handle.includes(term.slice(1))
  return !!handle?.includes(term) || !!member.full_name?.toLowerCase().includes(term)
    || memberCode(member.membership_id).startsWith(term.replace(/^#/, '').toUpperCase())
}

const date = new Intl.DateTimeFormat('en-PH', { timeZone: 'Asia/Manila', dateStyle: 'medium' })
export function manilaDate(value: string) {
  return date.format(new Date(value))
}
