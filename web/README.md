# GymTara staff dashboard

Staff and owners use a one-time email code. The login page does not create
accounts. Supabase Auth identifies the user, and the app checks their
`gym_staff` role before opening `/dashboard` for Silog Strength Club. The database enforces access
with RLS. An authenticated member without an assignment gets an access message.

## Local setup

Start Docker, then run from the project root with the local Supabase CLI.

```sh
supabase start
supabase migration up --local
docker exec -i supabase_db_GymTara psql -U postgres -1 -v ON_ERROR_STOP=1 < supabase/seed.sql
```

If Supabase was already running when the email templates changed, use
`supabase stop` and `supabase start` to reload the configuration without resetting
the database. Copy web/.env.example to web/.env.local if missing and set
VITE_SUPABASE_URL to http://127.0.0.1:54321 and VITE_SUPABASE_ANON_KEY to the
local anon key. Do not put server secrets in Vite environment variables.

```sh
cd web
npm ci
npm run dev
```

Open [the dashboard](http://127.0.0.1:5173). Select **Use demo owner** or enter
one of the emails below, then select **Send sign-in code**. Open the
[local inbox](http://127.0.0.1:54324) and use the newest six-digit code for
that address within ten minutes. Wait 30 seconds before requesting a new code.
The demo shortcut and inbox link appear only in local development.

| Email | Expected access |
|---|---|
| mika@gymtara.example | Silog Strength Club owner |
| nico@gymtara.example | Silog Strength Club staff |
| bea@gymtara.example | Former demo owner, staff access denied |
| jules@gymtara.example | Member only, staff access denied |

The session survives refresh in this tab. Sign out before leaving a shared
computer. Staff access is rechecked on window focus and every minute.
The overview shows up to ten recent check-ins in Manila time with manual
refresh. It does not retrieve names, phone numbers or payment details.

## Membership plans

Open **Plans** at `/plans`. Mika can create monthly plans and visit passes.
Nico can view both active and inactive plans. Members cannot use this dashboard.

1. Choose **+ New plan**, enter a name, select the type and enter a peso price
   with at most two decimal places. A visit pass needs a positive whole visit count.
2. Choose **Edit** to change the name, price, included visits or availability.
   The type is fixed. Create a new plan to change types.
3. Clear **Available to members** to retire a plan. Existing balances, expiry
   dates and historical payments stay intact.
4. Choose **Delete** inside the editor and confirm to permanently remove an
   unused plan. The database prevents deletion of plans linked to memberships.

## Cash payments

Run `supabase functions serve` from the repository root in a separate terminal.
Keep it running alongside Vite. Both functions use the signed-in user's session.

1. On a new fictional member account, save a plan in the mobile app and note
   the member code on Home. Use a separate staff account for payment.
2. Sign in as Mika or Nico. Open **Members**, filter by **Pending** and
   search by username (with or without `@`), name or member code. **Review** logs access to the member's
   details. Confirm the email matches before collecting cash.
3. Check the current price and resulting expiry or visit balance. Select
   **Record cash payment**, then confirm the simulated amount received.
4. Match the receipt suffix and balance on mobile. To test renewal, reopen
   the active membership and review the new total before confirming again.

If the connection drops, reload history and check the receipt before recording
another payment. A fresh confirmation can add another month or visit pack.
Pending online payments, missing or retired plans, revoked memberships and
recording your own payment block the cash action. The seeded Sam account has
a pending online payment, so use a new fictional member to test activation.

## Checks

Use Node 24. Run `npm test`, `npm run lint` and `npm run build` in web/.
Run `supabase test db` from the repository root after seeding. Test a wrong
code, reload after login, check that legacy gym URLs redirect to /dashboard, and confirm sign-out
returns to the login page. The local mailbox is for development only.
