import { useAttendance } from '../hooks/useAttendance'

const manila = new Intl.DateTimeFormat('en-PH', {
  timeZone: 'Asia/Manila', month: 'short', day: 'numeric', year: 'numeric',
  hour: 'numeric', minute: '2-digit',
})

export default function AttendancePage() {
  const attendance = useAttendance()
  return (
    <section className="panel">
      <div className="section-heading">
        <div><h2>Recent check-ins</h2><p>Latest 10 entries in Manila time</p></div>
        <button disabled={attendance.isFetching} onClick={() => attendance.refetch()}>
          {attendance.isFetching ? 'Loading…' : 'Refresh'}
        </button>
      </div>
      {attendance.isError ? <p role="alert">Couldn’t load attendance. Try refreshing.</p>
        : attendance.data?.length === 0 ? <p>No check-ins yet.</p>
        : attendance.data && (
          <table>
            <thead><tr><th>Check-in time</th><th>Method</th><th>Billable visit</th></tr></thead>
            <tbody>{attendance.data.map(row => (
              <tr key={row.id}>
                <td>{manila.format(new Date(row.checked_in_at))}</td>
                <td>{row.source === 'manual' ? 'Manual' : row.source.toUpperCase()}</td>
                <td>{row.counts_as_visit ? 'Yes' : 'No'}</td>
              </tr>
            ))}</tbody>
          </table>
        )}
    </section>
  )
}
