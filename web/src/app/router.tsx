import Loading from './Loading'
import { lazy, Suspense } from 'react'
import { NavLink, Navigate, Route, Routes } from 'react-router-dom'
import { useLogout, useSession } from '../features/auth/hooks/useSession'
import LoginPage from '../features/auth/pages/LoginPage'
import AttendancePage from '../features/attendance/pages/AttendancePage'
import StaffAccess from '../features/staff/StaffAccess'

const RevenuePage = lazy(() => import('../features/revenue/RevenuePage'))
const StaffPage = lazy(() => import('../features/staff/StaffPage'))
const MembersPage = lazy(() => import('../features/members/pages/MembersPage'))
const TagsPage = lazy(() => import('../features/tags/TagsPage'))
const PlansPage = lazy(() => import('../features/plans/pages/PlansPage'))

export default function Router() {
  const { id, access } = useSession()
  const logout = useLogout()
  if (id === undefined) return <Loading>Restoring session…</Loading>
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
      {logout.isPending ? <Loading>Signing out…</Loading>
        : access.isPending ? <Loading>Checking gym access…</Loading>
        : access.isError ? <main className="message"><h1>Couldn’t check access</h1>
            <button onClick={() => access.refetch()}>Retry</button></main>
        : !access.data ? <StaffAccess />
        : <main className="overview">
            <div className="gym">
              <h1>{access.data.name}</h1>
              <span>{access.data.role === 'owner' ? 'Owner' : 'Staff'}</span>
            </div>
            <nav aria-label="Dashboard">
              <NavLink to="/dashboard">Attendance</NavLink>
              <NavLink to="/members">Members</NavLink>
              <NavLink to="/plans">Plans</NavLink>
              <NavLink to="/tags">NFC tags</NavLink>
            {access.data.role === 'owner' && <NavLink to="/revenue">Revenue</NavLink>}
            {access.data.role === 'owner' && <NavLink to="/staff">Staff</NavLink>}
            </nav>
            <Suspense fallback={<Loading>Loading…</Loading>}>
              <Routes>
                <Route path="/dashboard" element={<AttendancePage owner={access.data.role === 'owner'} />} />
                <Route path="/members" element={<MembersPage owner={access.data.role === 'owner'} />} />
                <Route path="/plans" element={<PlansPage owner={access.data.role === 'owner'} />} />
                <Route path="/tags" element={<TagsPage owner={access.data.role === "owner"} />} />
                {access.data.role === 'owner' && <Route path="/revenue" element={<RevenuePage />} />}
                {access.data.role === 'owner' && <Route path="/staff" element={<StaffPage />} />}
                <Route path="*" element={<Navigate to="/dashboard" replace />} />
              </Routes>
            </Suspense>
          </main>}
    </>
  )
}
