# GymTara staff dashboard

Staff and owners can use their GymTara email and password from Android.
Password sign-in sends no email. **Forgot password? Use an email link or code**
keeps the hosted sign-in link and local verification code available. Google sign-in can create an Auth identity. Access requires an assignment or acceptance of an owner invitation. Supabase Auth identifies the user, and the app checks their
`gym_staff` role before opening `/dashboard` for Silog Strength Club. The database enforces access
with RLS. An authenticated member without an assignment gets an access message.

## Appearance and help

The dashboard starts in white. Open **Settings** beside **Sign out** and
toggle **Dark mode**. The preference belongs to the browser and is independent
of Android. The information button beside a page heading opens help.
Press Escape or use Close to return to the page.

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

Open [the dashboard](http://127.0.0.1:5173). Select **Use demo owner** or choose
**Forgot password? Use an email link or code** and enter one of the emails below.
Select **Send sign-in email**. Open the
[local inbox](http://127.0.0.1:54324) and use the newest six-digit code for
that address within ten minutes. Wait 30 seconds before requesting a new code.
The demo shortcut and inbox link appear only in local development.

| Email | Expected access |
|---|---|
| mika@gymtara.example | Silog Strength Club owner |
| nico@gymtara.example | Silog Strength Club staff |
| bea@gymtara.example | Former demo owner, staff access denied |
| jules@gymtara.example | Member only, staff access denied |

After email sign-in, open **Settings → Set a new password**. Enter the same
password twice (at least eight characters). If asked to sign in again, use
a fresh email link or code. This updates the current staff account only.

The session survives refresh in this tab. Sign out before leaving a shared
computer. Staff access is rechecked on window focus and every minute.

## Attendance and members

Attendance opens on the current Monday–Sunday week. Switch to Daily, Monthly or
Yearly and use the arrows to browse earlier periods. Today returns to the current
period. Manila time determines the boundaries. Walk-ins include every recorded
check-in, including repeat visits. Unique visitors counts each member once per
period. Billable visits count entries marked by the check-in rules.
Select a member in the report to see their lifetime history, 12 visits per page.
The report shows separate member, time, date, method and billing columns.
It batches Realtime arrivals into one refresh per second while visible, refreshes every 30 seconds as
a fallback and supports manual refresh. See [NFC tags](../docs/nfc-check-in.md)
for owner registration, downloadable QR codes and deactivation.

Members shows 20 rows per page. Search and status filters apply to the full
directory before paging. At the 100-member target this uses one small directory
request and keeps searches local. In Members, select a username or Review for payments and check-ins. Owners can
use Add member with an existing verified, onboarded username. This creates a
pending membership. The member still selects a plan on mobile. Under Manage,
owners can edit the profile name or archive access after payments have settled.
Find archived members under Revoked and choose Manage → Restore member to
restore the previous status without extending the term or adding visits.
Changes and individual detail views are audited.

## Manual check-in

When a member cannot tap, staff or owners can open **Members → Review → Check-ins**.
Verify the member code and identity at the desk, select **Manual check-in**, then
**Confirm check-in**. The dashboard needs a connection. If the response is lost,
refresh visits and check the latest entry before trying again.

The same 60-second duplicate window covers taps and desk entries. A visit pass
uses at most one credit per Manila day. A later return that day is allowed even
if the first visit used the last credit. The attendance report labels desk
entries **Manual**. Each saved desk entry logs the staff account and member.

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


## Staff management

Open **Staff** as the owner. Enter a separate staff email, click **Add staff**
and **Copy dashboard link**. Share the link with the intended person.
GymTara sends no invitation email. Invitations expire after seven days.
New staff use **Continue with Google** on the hosted login page with that exact
email and choose **Accept staff invitation**. Existing verified accounts can
also use their password. Use a separate identity from any customer profile.

Owners can cancel an invitation or confirm **Revoke access**. The next
protected request checks the current assignment. An open tab may still show
previously loaded content until its next role check. Revocation retains
the person's account and historical transactions.

For local testing use the demo owner to invite bea@gymtara.example. Open a
private browser window, sign in with the local inbox code and accept.
Verify the Staff tab is absent. Revoke the assignment from the owner window.

### Sandbox revenue

Owners can open **Revenue** and move between years. Totals count paid cash
and PayMongo test receipts by Manila settlement month, including monthly
amounts retained after customer deletion. This single-gym report shows gross
receipts. It excludes pending, failed and cancelled payments. Test payments
have no real settlement value. Staff and customers cannot call the report.
