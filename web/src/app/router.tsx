import { Navigate, Route, Routes, useParams } from 'react-router-dom'
import { useLogout, useSession } from '../features/auth/hooks/useSession'
import LoginPage from '../features/auth/pages/LoginPage'
import AttendancePage from '../features/attendance/pages/AttendancePage'
import type { StaffGym } from '../features/auth/access'

function GuardedGym({ gyms }: { gyms: StaffGym[] }) {
  const { gymId } = useParams()
  const gym = gyms.find(item => item.id === gymId)
  if (!gym) return <Navigate to={'/dashboard/' + gyms[0].id} replace />
  return <AttendancePage gym={gym} gyms={gyms} />
}

export default function Router() {
  const { id, gyms } = useSession()
  const logout = useLogout()
  if (id === undefined) return <p className="message" role="status">Restoring session…</p>
  if (!id) return (
    <Routes>
      <Route path="/login" element={<LoginPage />} />
      <Route path="*" element={<Navigate to="/login" replace />} />
    </Routes>
  )

  return (
    <>
      <header>
        <div className="brand"><img src="/mark.svg" alt="" />GymTara</div>
        <button disabled={logout.isPending} onClick={() => logout.mutate()}>Sign out</button>
      </header>
      {logout.isError && <p role="alert" className="message">Sign-out failed. Check your connection and try again.</p>}
      {logout.isPending ? <p className="message" role="status">Signing out…</p>
        : gyms.isPending ? <p className="message" role="status">Checking gym access…</p>
        : gyms.isError ? <main className="message"><h1>Couldn’t check access</h1>
            <button onClick={() => gyms.refetch()}>Retry</button></main>
        : !gyms.data.length ? <main className="message"><h1>Staff access required</h1>
            <p>This account has no staff assignment. Sign out to use a different account.</p></main>
        : <Routes>
            <Route path="/dashboard/:gymId" element={<GuardedGym gyms={gyms.data} />} />
            <Route path="*" element={<Navigate to={'/dashboard/' + gyms.data[0].id} replace />} />
          </Routes>}
    </>
  )
}
