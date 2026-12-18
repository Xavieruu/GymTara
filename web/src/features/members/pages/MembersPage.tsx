import { useState } from 'react'
import { useMembers } from '../hooks/useMembers'
import { memberName, memberCode, manilaDate, matchesMember, type Member } from '../member'
import MemberDialog from './MemberDialog'
import '../members.css'

export default function MembersPage() {
  const list = useMembers()
  const [search, setSearch] = useState('')
  const [status, setStatus] = useState('all')
  const [selected, select] = useState<Member | null>(null)
  const rows = list.data?.filter(member => matchesMember(member, search, status))
  const pending = list.data?.filter(member => member.status === 'pending').length
  return (
    <section className="panel directory">
      <div className="section-heading">
        <div>
          <h2>Members</h2>
          {list.data && <p>{list.data.length} enrolled · {pending} pending</p>}
        </div>
        <button disabled={list.isFetching} onClick={() => list.refetch()}>Refresh</button>
      </div>
      <div className="member-search">
        <input type="search" aria-label="Search by username, name or member code" placeholder="Username, name or code"
          value={search} onChange={e => setSearch(e.target.value)} />
        <select aria-label="Membership status" value={status} onChange={e => setStatus(e.target.value)}>
          <option value="all">All statuses</option>
          <option value="pending">Pending</option>
          <option value="active">Active</option>
          <option value="expired">Expired / used up</option>
          <option value="revoked">Revoked</option>
        </select>
      </div>
      {list.isPending ? <p role="status">Loading members…</p>
        : list.isError ? <p role="alert">Couldn’t load members. Refresh to try again.</p>
        : !rows?.length ? <p role="status">{list.data.length ? 'No members match your filters.' : 'No memberships yet.'}</p>
        : <ul>{rows.map(member => (
          <li key={member.membership_id}>
            <div><strong>{memberName(member)}</strong>
              <small>{member.username && member.full_name && member.full_name + ' · '}#{memberCode(member.membership_id)}</small></div>
            <span className={'member-state ' + member.status}>{member.status}</span>
            <p>{member.last_visit ? 'Last visit · ' + manilaDate(member.last_visit) : 'No visits yet'}</p>
            <button aria-label={'Review ' + (member.username || member.full_name || memberCode(member.membership_id))}
              onClick={() => select(member)}>Review <span aria-hidden="true">→</span></button>
          </li>
        ))}</ul>}
      {selected && <MemberDialog member={selected} close={() => select(null)} />}
    </section>
  )
}
