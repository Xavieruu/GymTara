import { InfoHeading } from '../../../app/Controls'
import Loading from '../../../app/Loading'
import { useState } from 'react'
import { useAttendance } from '../hooks/useAttendance'
import { busiest, periods, range, today, type Period } from '../report'
import { memberName, memberCode, type Member } from '../../members/member'
import MemberDialog from '../../members/pages/MemberDialog'
import { Visits } from '../../members/pages/Visits'
import '../attendance.css'

export default function AttendancePage({ owner }: { owner: boolean }) {
  const [period, setPeriod] = useState<Period>('week')
  const [anchor, setAnchor] = useState('')
  const [page, setPage] = useState(0)
  const [selected, select] = useState<Member | null>(null)
  const now = today()
  const interval = range(period, anchor || now)
  const attendance = useAttendance(period, interval.start, page)
  const report = attendance.data
  const values = interval.labels.map((_, i) => report?.buckets[i + (period === 'day' ? 0 : 1)] ?? 0)
  const peak = Math.max(1, ...values)
  function go(date: string) {
    setAnchor(date && range(period, date).next <= now ? date : '')
    setPage(0)
  }

  return (
    <section className="attendance">
      <div className="section-heading">
        <InfoHeading title="Attendance">Times are in Manila time. QR and NFC share a 60-second duplicate window. A new QR code does not reset it. Later scans add attendance entries. Monthly plans never deduct visits. Each member counts as one unique visitor per period. A billable visit deducts one entry from a pass.</InfoHeading>
        <div className="switcher" role="group" aria-label="Report period">
          {Object.entries(periods).map(([key, label]) => (
            <button
              key={key}
              aria-pressed={key === period}
              onClick={() => {
                setPeriod(key as Period)
                setPage(0)
              }}
            >
              {label}
            </button>
          ))}
        </div>
      </div>
      <div className="panel report" aria-busy={attendance.isFetching}>
        <div className="range">
          <button aria-label="Previous period" onClick={() => go(interval.previous)}>
            ‹
          </button>
          <strong>{interval.title}</strong>
          <button aria-label="Next period" disabled={interval.next > now} onClick={() => go(interval.next)}>
            ›
          </button>
          <button onClick={() => go('')}>Today</button>
          <button className="reload" aria-label="Refresh attendance" title="Refresh attendance" disabled={attendance.isFetching} onClick={() => attendance.refetch()}>
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
              <path d="M20 10a8 8 0 1 0 0 5M20 4v6h-6"/>
            </svg>
          </button>
        </div>
        {attendance.isError ? (
          <p role="alert">
            Couldn’t load attendance. <button onClick={() => attendance.refetch()}>Retry</button>
          </p>
        ) : !report ? (
          <Loading>Loading attendance…</Loading>
        ) : (
          <>
            <dl className="totals">
              <div>
                <dt>Check-ins</dt>
                <dd>{report.total}</dd>
              </div>
              <div>
                <dt>Unique visitors</dt>
                <dd>{report.people}</dd>
              </div>
              <div>
                <dt>Billable visits</dt>
                <dd>{report.billable}</dd>
              </div>
            </dl>
            {report.total > 0 && <p className="peak-summary">{busiest(period, interval.labels, values)}</p>}
            {!report.total ? (
              <p className="empty-plot">No check-ins during this period.</p>
            ) : (
              <div className={'plot ' + period} aria-label="Check-ins by interval" role="group">
                {interval.labels.map((label, i) => (
                  <div
                    key={label}
                    tabIndex={0}
                    role="img"
                    aria-label={label + ' · ' + values[i] + ' check-ins'}
                  >
                    <span>
                      {label} · {values[i]}
                    </span>
                    <div style={{ height: (values[i] / peak) * 100 + '%' }}>
                      <b>{values[i] || ''}</b>
                    </div>
                    <small>{label}</small>
                  </div>
                ))}
              </div>
            )}
          </>
        )}
      </div>
      {report && report.total > 0 && !attendance.isError && (
        <div className="panel ledger">
          <div className="section-heading">
            <h2>Check-ins</h2>
            <p>Newest first{attendance.dataUpdatedAt > 0 && <> · Updated {new Date(attendance.dataUpdatedAt).toLocaleTimeString('en-PH', { timeZone: 'Asia/Manila', hour: 'numeric', minute: '2-digit' })} Manila time</>}</p>
          </div>
          <Visits
            entries={report.entries}
            total={report.total}
            page={page}
            setPage={setPage}
            identity={(row) => (
              <button className="person" onClick={() => select({ ...row, last_visit: row.checked_in_at })}>
                {memberName(row)}
                <small>
                  {row.username && row.full_name && row.full_name + ' · '}#{memberCode(row.membership_id)}
                </small>
              </button>
            )}
          />
        </div>
      )}
      {selected && (
        <MemberDialog member={selected} owner={owner} initial="Check-ins" close={() => select(null)} />
      )}
    </section>
  )
}
