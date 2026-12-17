# GymTara staff dashboard

Staff and owners use a one-time email code. The login page does not create
accounts. Supabase Auth identifies the user, and the app checks their
`gym_staff` rows before loading an assigned gym. The database enforces access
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
| bea@gymtara.example | Alon Fitness owner |
| jules@gymtara.example | Member only, staff access denied |

The session survives refresh in this tab. Sign out before leaving a shared
computer. Assigned gyms are rechecked on window focus and every minute.
The overview shows up to ten recent check-ins in Manila time with manual
refresh. It does not retrieve names, phone numbers or payment details.

## Checks

Use Node 24. Run `npm test`, `npm run lint` and `npm run build` in web/.
Run `supabase test db` from the repository root after seeding. Test a wrong
code, reload after login, try the other gym's URL, and confirm sign-out
returns to the login page. The local mailbox is for development only.
