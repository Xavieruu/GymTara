import { useInvitation } from './hooks'

export default function StaffAccess() {
  const { pending, join } = useInvitation()
  if (pending.isPending) return <p className="message" role="status">Checking invitations…</p>
  return <main className="message">
    {pending.data ? <>
      <h1>Join the staff team</h1>
      <p>Silog Strength Club invited you to manage attendance and members and record cash payments.
        You’ll need a separate account to use the customer app.</p>
      <button disabled={join.isPending} onClick={() => join.mutate(pending.data)}>
        {join.isPending ? 'Joining…' : 'Accept staff invitation'}
      </button>
      {join.isError && <p role="alert">Couldn’t accept. Check that the invitation is still active and that you’re using a separate staff account.</p>}
    </> : <>
      <h1>Staff access required</h1>
      <p>This dashboard is for gym owners and staff. Customers can sign in on the GymTara Android app. Sign out to use a different account.</p>
      {pending.isError && <p role="alert">Couldn’t check for an invitation.</p>}
      <button disabled={pending.isFetching} onClick={() => pending.refetch()}>Check for invitation</button>
    </>}
  </main>
}
