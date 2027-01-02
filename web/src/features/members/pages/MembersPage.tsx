import { useRef, useState } from 'react'
import { useMembers } from '../hooks/useMembers'
import { memberName, memberCode, manilaDate, manilaTime, matchesMember, type Member } from '../member'
import MemberDialog from './MemberDialog'
import { AddMember } from './Management'

const pageSize = 20

export default function MembersPage({ owner }: { owner: boolean }) {
  const [page, setPage] = useState(0)
  const heading = useRef<HTMLHeadingElement>(null)
  const [adding, setAdding] = useState(false)
  const list = useMembers()
  const [search, setSearch] = useState('')
  const [status, setStatus] = useState('all')
  const [selected, select] = useState<Member | null>(null)
  const rows = list.data?.filter((member) => matchesMember(member, search, status))
  const count = rows?.length ?? 0
  const current = Math.min(page, Math.max(0, Math.ceil(count / pageSize) - 1))
  const start = current * pageSize
  function go(next: number) {
    setPage(next)
    heading.current?.focus()
    heading.current?.scrollIntoView({ block: 'start' })
  }
  const pending = list.data?.filter((member) => member.status === 'pending').length
  return (
    <section className="panel directory">
      <div className="section-heading">
        <div>
          <h2 ref={heading} tabIndex={-1}>Members</h2>
          {list.data && (
            <p>
              {list.data.length} enrolled · {pending} pending
            </p>
          )}
        </div>
        <div className="actions">
          {owner && (
            <button className="enroll" onClick={() => setAdding(true)}>
              Add member
            </button>
          )}
          <button disabled={list.isFetching} onClick={() => list.refetch()}>
            {list.isFetching ? 'Refreshing…' : 'Refresh'}
          </button>
        </div>
      </div>
      <div className="member-search">
        <input
          type="search"
          aria-label="Search by username, name or member code"
          placeholder="Username, name or code"
          value={search}
          onChange={(e) => { setSearch(e.target.value); setPage(0) }}
        />
        <select aria-label="Membership status" value={status} onChange={(e) => { setStatus(e.target.value); setPage(0) }}>
          <option value="all">All statuses</option>
          <option value="pending">Pending</option>
          <option value="active">Active</option>
          <option value="expired">Expired / used up</option>
          <option value="revoked">Revoked</option>
        </select>
      </div>
      {list.isPending ? (
        <p role="status">Loading members…</p>
      ) : list.isError ? (
        <p role="alert">Couldn’t load members. Refresh to try again.</p>
      ) : !rows?.length ? (
        <div>
          <p role="status">{list.data.length ? 'No members match your filters.' : 'No memberships yet.'}</p>
          {list.data.length > 0 && <button onClick={() => { setSearch(''); setStatus('all'); setPage(0) }}>Clear filters</button>}
        </div>
      ) : (
        <>
          <p role="status">{start + 1}–{Math.min(start + pageSize, count)} of {count} {count === 1 ? 'member' : 'members'}</p>
          <ul>
            {rows.slice(start, start + pageSize).map((member) => (
              <li key={member.membership_id}>
                <div>
                  <button className="person" onClick={() => select(member)}>
                    {memberName(member)}
                  </button>
                  <small>
                    {member.username && member.full_name && member.full_name + ' · '}#
                    {memberCode(member.membership_id)}
                  </small>
                </div>
                <span className={'member-state ' + member.status}>{member.status}</span>
                <p>{member.last_visit ? <>Last visit · {manilaDate(member.last_visit)}</> : 'No visits yet'}</p>
                <strong className="last-time">{member.last_visit && manilaTime(member.last_visit)}</strong>
                <button
                  aria-label={
                    'Review ' + (member.username || member.full_name || memberCode(member.membership_id))
                  }
                  onClick={() => select(member)}
                >
                  Review <span aria-hidden="true">→</span>
                </button>
              </li>
            ))}
          </ul>
          {count > pageSize && <div className="pager">
            <button disabled={!current} onClick={() => go(current - 1)}>Previous</button>
            Page {current + 1} of {Math.ceil(count / pageSize)}
            <button disabled={start + pageSize >= count} onClick={() => go(current + 1)}>Next</button>
          </div>}
        </>
      )}
      {adding && <AddMember close={() => setAdding(false)} />}
      {selected && <MemberDialog owner={owner} member={selected} close={() => select(null)} />}
    </section>
  )
}
