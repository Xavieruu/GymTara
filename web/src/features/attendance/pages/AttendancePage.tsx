import { useNavigate } from 'react-router-dom'
import type { StaffGym } from '../../auth/access'
import { useAttendance } from '../hooks/useAttendance'

const manila = new Intl.DateTimeFormat('en-PH', {
  timeZone: 'Asia/Manila', month: 'short', day: 'numeric', year: 'numeric',
  hour: 'numeric', minute: '2-digit',
})

export default function AttendancePage({ gym, gyms }: { gym: StaffGym, gyms: StaffGym[] }) {
  const attendance = useAttendance(gym.id)
  const navigate = useNavigate()
  return (
    <main className="overview">
      {gyms.length > 1 && (
        <select aria-label="Switch gym" value={gym.id}
          onChange={event => navigate('/dashboard/' + event.target.value)}>
          {gyms.map(item => <option key={item.id} value={item.id}>{item.name}</option>)}
        </select>
      )}
      <div className="gym"><h1>{gym.name}</h1><span>{gym.role === 'owner' ? 'Owner' : 'Staff'}</span></div>
      <section className="attendance">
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
    </main>
  )
}
