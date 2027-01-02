import { QueryClient, QueryClientProvider, onlineManager } from '@tanstack/react-query'
import { Settings } from './Controls'
import DashboardNav from './DashboardNav'
import Loading from './Loading'
import { lazy, Suspense, useState, useSyncExternalStore, type ReactNode } from 'react'
import { Navigate, Route, Routes } from 'react-router-dom'
import { useLogout, useSession } from '../features/auth/hooks/useSession'
import LoginPage from '../features/auth/pages/LoginPage'
import StaffAccess from '../features/staff/StaffAccess'

const AttendancePage = lazy(() => import('../features/attendance/pages/AttendancePage'))
const RevenuePage = lazy(() => import('../features/revenue/RevenuePage'))
const StaffPage = lazy(() => import('../features/staff/StaffPage'))
const MembersPage = lazy(() => import('../features/members/pages/MembersPage'))
const TagsPage = lazy(() => import('../features/tags/TagsPage'))
const PlansPage = lazy(() => import('../features/plans/pages/PlansPage'))

const subscribeOnline = onlineManager.subscribe.bind(onlineManager)
const isOnline = () => onlineManager.isOnline() && navigator.onLine !== false

// Keep reports, open dialogs and owner-only data scoped to the current role.
// The access query and invitation flow stay outside so they can refresh access.
function DashboardSession({ children }: { children: ReactNode }) {
  const [client] = useState(() => new QueryClient())
  return <QueryClientProvider client={client}>{children}</QueryClientProvider>
}

export default function Router() {
  const { id, access } = useSession()
  const online = useSyncExternalStore(subscribeOnline, isOnline)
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
      {access.data && <a className="skip" href="#workspace">Skip to content</a>}
      <header>
        <div className="brand"><img src="/mark.svg" alt="" />GymTara</div>
        <div className="header-actions"><Settings key={id} canSetPassword={Boolean(access.data) && access.isSuccess} />
        <button disabled={logout.isPending} onClick={() => logout.mutate()}>Sign out</button></div>
      </header>
      {!online && <p role="alert" className="message">Offline. Reconnect before making changes. Check the latest records before retrying.</p>}
      {logout.isError && <p role="alert" className="message">Sign-out failed. Check your connection and try again.</p>}
      {logout.isPending ? <Loading>Signing out…</Loading>
        : access.isPending ? <Loading>Checking gym access…</Loading>
        : access.isError ? <main className="message"><h1>Couldn’t check access</h1>
            <button onClick={() => access.refetch()}>Retry</button></main>
        : !access.data ? <StaffAccess />
        : <DashboardSession key={id + access.data.role}>
          <main className="overview">
            <aside className="rail">
              <div className="gym">
                <h1>{access.data.name}</h1>
                <span>{access.data.role === 'owner' ? 'Owner' : 'Staff'}</span>
              </div>
              <DashboardNav owner={access.data.role === 'owner'} />
            </aside>
            <div className="workspace" id="workspace" tabIndex={-1}>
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
            </div>
          </main></DashboardSession>}
    </>
  )
}
