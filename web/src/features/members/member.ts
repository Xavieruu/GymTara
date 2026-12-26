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
  payments: { id: string; amount: number; status: string; provider: string; paid_at: string | null }[]
}

export function memberCode(id: string) {
  return (id.slice(0, 4) + id.slice(-4)).toUpperCase()
}

export function memberName(member: Pick<Member, 'username' | 'full_name'>) {
  return member.username ? '@' + member.username : member.full_name || 'Member'
}

export function matchesMember(member: Member, search: string, status: string) {
  const term = search.trim().toLowerCase()
  if (status !== 'all' && member.status !== status) return false
  const handle = member.username?.toLowerCase()
  if (term.startsWith('@')) return !!handle && handle.includes(term.slice(1))
  return (
    !!handle?.includes(term) ||
    !!member.full_name?.toLowerCase().includes(term) ||
    memberCode(member.membership_id).startsWith(term.replace(/^#/, '').toUpperCase())
  )
}

const date = new Intl.DateTimeFormat('en-PH', { timeZone: 'Asia/Manila', dateStyle: 'medium' })
export function manilaDate(value: string) {
  return date.format(new Date(value))
}

export type Visit = { id: string; checked_in_at: string; source: string; counts_as_visit: boolean }
const time = new Intl.DateTimeFormat('en-US', { timeZone: 'Asia/Manila', hour: 'numeric', minute: '2-digit' })
export const manilaTime = (value: string) => time.format(new Date(value))
const scanTime = new Intl.DateTimeFormat('en-US', { timeZone: 'Asia/Manila', hour: 'numeric', minute: '2-digit', second: '2-digit' })
export const manilaScanTime = (value: string) => scanTime.format(new Date(value))

export type EntryResult =
  | {
      ok: true
      status: 'checked_in' | 'duplicate' | 'return_visit'
      checked_in_at: string
      counts_as_visit: boolean
      visits_remaining: number | null
    }
  | { ok: false; status: string }

export function entryMessage(entry: EntryResult) {
  if (entry.status === 'duplicate' && 'checked_in_at' in entry)
    return 'Already checked in at ' + manilaTime(entry.checked_in_at) + '. No new entry.'
  if ((entry.status === 'checked_in' || entry.status === 'return_visit') && 'checked_in_at' in entry) {
    const time = manilaTime(entry.checked_in_at)
    if (entry.status === 'return_visit') return 'Return recorded at ' + time + '. No visit deducted.'
    const balance = entry.visits_remaining
    return (
      'Checked in at ' +
      time +
      '.' +
      (entry.counts_as_visit ? ' ' + balance + (balance === 1 ? ' visit left.' : ' visits left.') : '')
    )
  }
  const reasons: Record<string, string> = {
    expired: 'Membership expired.',
    pending: 'Membership pending.',
    revoked: 'Access revoked.',
    no_visits: 'No visits left.',
  }
  return 'No entry. ' + (reasons[entry.status] ?? 'Check the membership and refresh.')
}
