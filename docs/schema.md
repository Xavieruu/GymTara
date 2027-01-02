# Database Schema (Supabase / Postgres)

Plain-language reference for the database. Source of truth is `supabase/migrations/`; keep this file in sync when the schema changes.

**Global conventions**
- Table and column names are `snake_case`; tables are plural.
- Primary keys are `uuid` (default `gen_random_uuid()`) unless noted.
- Money is stored as **integer centavos** (`price_centavos`, `amount_centavos`).
- Timestamps are `timestamptz` (UTC). Expiry and "visit day" are computed in `Asia/Manila`.
- Every table has RLS **enabled**.
- **No workout data exists in this database.** Workouts live only on the member's phone.

---

## Relationships

```
auth.users 1──1 profiles
gyms 1──* gym_staff *──1 auth.users           (who works at a gym, and as what)
gyms 1──* membership_plans
gyms 1──* nfc_tags
profiles 1──* memberships *──1 gyms           (how a member belongs to a gym)
membership_plans 1──* memberships
memberships 1──* payments
memberships 1──* check_ins
memberships 1──* audit_log
nfc_tags 1──* check_ins *──1 profiles
gyms 1──* check_ins
gyms 1──* audit_log
```

Members are linked to gyms **only through `memberships`**. Staff are linked to gyms **only through `gym_staff`**.

---

## Tables

### `gyms`
A unique index on a constant permits only one gym row. Its ID remains in NFC payloads and foreign keys. Enrollment requires no gym code.

| Column | Type | Notes |
|--------|------|-------|
| `id` | uuid PK | |
| `name` | text, not null | |
| `address` | text | |
| `created_at` | timestamptz | default `now()` |

### `gym_staff`
Who works at which gym. The **only** source of staff/owner roles.
| Column | Type | Notes |
|--------|------|-------|
| `gym_id` | uuid FK to `gyms` | |
| `user_id` | uuid FK to `auth.users` | |
| `role` | text | check in (`staff`, `owner`) |
| `created_at` | timestamptz | |

Unique on (`gym_id`, `user_id`). Clients cannot write to this table.

### `profiles`
One row per user (member or staff). **No role and no gym column.**
| Column | Type | Notes |
|--------|------|-------|
| `id` | uuid PK, FK to `auth.users` | |
| `full_name` | text | |
| `username` | text | Unique ignoring case. Existing profiles may have no username. |
| `phone` | text | |
| `phone_verified` | boolean | default false |
| `age_confirmed_at` | timestamptz | Member confirmed 18+ |
| `consent_version` | text | Privacy notice version accepted |
| `consent_at` | timestamptz | |
| `created_at` | timestamptz | |

### `membership_plans`
| Column | Type | Notes |
|--------|------|-------|
| `id` | uuid PK | |
| `gym_id` | uuid FK to `gyms` | |
| `name` | text | e.g. "Monthly" |
| `type` | text | check in (`monthly`, `per_visit`) |
| `price_centavos` | integer | not null, >= 0 |
| `visits_included` | integer | Positive count only for `per_visit` |
| `is_active` | boolean | default true |

Owners can change the name, price, visit count and availability. To change the
plan type, deactivate the original and create a new plan. A referenced plan
cannot be deleted.

### `memberships`
A member's relationship with a gym.
| Column | Type | Notes |
|--------|------|-------|
| `id` | uuid PK | |
| `member_id` | uuid FK to `profiles` | |
| `gym_id` | uuid FK to `gyms` | |
| `plan_id` | uuid FK to `membership_plans` | Nullable until a plan is chosen |
| `status` | text | check in (`pending`, `active`, `revoked`) |
| `archived_from` | text | Previous pending or active status for reversible owner archives only. Null otherwise. |
| `valid_until` | timestamptz | End of day Asia/Manila; used for monthly plans |
| `visits_remaining` | integer | Only for per-visit passes |
| `cash_revision` | bigint | Increments with each successful cash payment |

- **"Expired" is not a stored status.** A membership is expired when `valid_until < now()`.
- MVP: unique on (`member_id`, `gym_id`) (one account, one gym).
- Created as `pending` when the member joins a gym.

- The plan must belong to the membership's gym. Monthly plans use a Manila
  expiry at 23:59:59 and passes use a nonnegative visit balance. An active
  membership requires the appropriate value, even if it has since expired.

### `payments`
| Column | Type | Notes |
|--------|------|-------|
| `id` | uuid PK | |
| `membership_id` | uuid FK to `memberships` | |
| `provider` | text | check in (`paymongo`, `cash`) |
| `provider_ref` | text | Provider payment/event ID or cash confirmation reference |
| `amount_centavos` | integer | |
| `status` | text | e.g. `pending`, `paid`, `failed`, `cancelled` |
| `paid_at` | timestamptz | |
| `recorded_by` | uuid | Staff user id for cash payments |
| `checkout_url` | text | Server-only hosted checkout link |
| `checkout_started_at` | timestamptz | Reservation time for recovery before publication |
| `checkout_plan_id` | uuid FK | Plan selected when checkout began |
| `checkout_visits` | integer | Purchased visit count, null for monthly plans |

At most one pending payment per membership. See [sandbox checkout](sandbox-checkout.md) for the reservation lifecycle.

Unique on (`provider`, `provider_ref`) to make webhook handling **idempotent**. No card or e-wallet details are ever stored.

Clients can select `id`, `membership_id`, `provider`, `amount_centavos`, `status`
and `paid_at` for visible rows. Select these fields explicitly. The reference
and recorder are server-only. Cash requires a recorder and PayMongo requires
a reference. Only paid rows have a payment timestamp. Cash payments use the current plan price. Staff must open an audited detail
view to read another member's payment history. The PayMongo webhook is planned.

### `nfc_tags`
| Column | Type | Notes |
|--------|------|-------|
| `id` | uuid PK | This is the `tag_id` in the payload |
| `gym_id` | uuid FK to `gyms` | |
| `label` | text | e.g. "Main entrance" |
| `token_hash` | text | Hash of the secret token; the raw token is shown once at creation and never stored |
| `is_active` | boolean | default true; deactivate lost/stolen tags |
| `created_at` | timestamptz | |

The server hashes the token bytes with SHA-256 before insertion. The column
requires 64 lowercase hexadecimal characters. Staff and owners can select
`id, gym_id, label, is_active, created_at` for their own gym. Select these
columns explicitly because client access to the hash is denied.

### `check_ins`
Attendance record. The service role can append records. The Phase 3 check-in
function verifies the member, tag, expiry, and cooldown before insertion.

| Column | Type | Notes |
|--------|------|-------|
| `id` | uuid PK | |
| `member_id` | uuid FK to `profiles` | |
| `gym_id` | uuid FK to `gyms` | |
| `tag_id` | uuid FK to `nfc_tags` | Null for manual check-ins |
| `checked_in_at` | timestamptz | Server time, default `now()` |
| `source` | text | check in (`nfc`, `qr`, `manual`) |
| `counts_as_visit` | boolean | True only for the first billable visit of the Manila day |

The member must have a membership at the recorded gym. NFC and QR entries
require a tag from that gym. Manual entries must omit the tag. A partial
unique index allows at most one billable visit per member, gym and Manila
calendar day. Extra non-billable entries are allowed. The table is included
in the Realtime publication for the future dashboard.

### `audit_log`
Records staff actions on member data. Written only by functions.
| Column | Type | Notes |
|--------|------|-------|
| `id` | uuid PK | |
| `gym_id` | uuid FK to `gyms` | |
| `actor_id` | uuid FK to `auth.users` | Must work at the gym when the event is inserted |
| `action` | text | e.g. `view_member_detail`, `cash_payment`, `manual_check_in`, `revoke_access` |
| `target_member_id` | uuid | Must match a membership at this gym |
| `created_at` | timestamptz | |

The service role can insert and read attendance and audit records. It cannot
update or delete them. Removing a staff assignment preserves prior audits.
Only the gym owner can read its audit log through the client.

## Suggested indexes and constraints

- `check_ins (gym_id, checked_in_at desc)`: live attendance list and reports
- `check_ins (member_id, gym_id, checked_in_at desc)`: debounce and same-day visit lookup
- `memberships (gym_id, status)`
- `payments (membership_id)`
- Foreign keys with sensible `on delete` rules (e.g. payments and check_ins should not silently vanish when a member deletes their account; anonymize instead, per the retention policy)

---

## Server functions (RPCs)

Onboarding, enrollment, plan selection and the member home query are implemented.
Staff detail and cash activation are implemented. Online check-in is implemented. PayMongo activation is postponed. An email code never sets `phone_verified`.

| Function | Who may call | What it does |
|----------|--------------|--------------|
| `accept_onboarding(confirmed_18, accepted, notice_version)` | Authenticated user with confirmed email | Requires two true declarations and v1. Updates only the caller's profile with server timestamps. Repeated acceptance of the same version preserves both timestamps. |
| `save_member_profile(requested_username, confirmed_18, accepted, notice_version)` | Verified user | Saves a username and onboarding choices in one transaction. Members with current consent can pass only the username to edit it. |
| `start_membership()` | Verified, onboarded member | Creates one pending membership at the single gym. Repeating the call preserves a pending choice. Active and revoked memberships cannot be restarted. |
| `select_membership_plan(requested_plan, expected_price, expected_visits)` | Verified, onboarded member | Locks the pending membership and checks the current offer against the displayed centavos and visit count (null for monthly). Changes only the plan ID. A pending payment blocks changes. |
| `member_home()` | Authenticated member | Returns null before enrollment. Otherwise returns the caller’s status, gym, available plan name, balance, Manila expiry and calendar days left, pending payment flag and last three check-ins under RLS. |
| `member_dashboard()` | Authenticated member | Adds the member code and own payment history to the home snapshot. Codes and short receipts are display references only. |
| `staff_members()` | Staff or owner | Lists membership IDs, usernames, names, computed status and last visit for the assigned gym. |
| `reserve_checkout(buyer, requested_plan)` | Service role | Locks the pending membership, snapshots plan terms and returns a reservation or existing hosted checkout. |
| `set_checkout_result(payment, session_ref, hosted_url)` | Service role | Attaches a checkout session or fails an unpublished reservation. Never grants access. |
| `record_cash(target, confirmation)` | Staff or owner through `staff-activate-membership` | Locks the membership and checks the caller, plan, current price and projected balance. Records payment, grant and audit atomically. Retrying a successful confirmation returns its original receipt. |
| `register_nfc_tag(tag_label)` | Owner | Generates the token and ID, stores a digest and returns one NDEF text payload. |
| `deactivate_nfc_tag(target)` | Owner | Retires the tag and retains history. |
| `attendance_report(period, anchor, page_number)` | Staff and owner | Manila calendar totals, distinct members, billable count, chart buckets and 12 visits per page starting at page zero. |
| `member_attendance(target, page_number)` | Staff and owner | Audited membership history with lifetime count, distinct Manila dates and latest visit. |
| `manage_member(action_name, target, handle, display_name)` | Owner | Audited pending enrollment, full name edit, archive or restore. Pending payments block archive. |
| `recent_attendance()` | Staff and owner | Latest ten visits with limited display identity. |
| `manual_check_in(target)` | Staff and owner | Validates membership UUID against the caller’s gym. Uses the same locked entry rules as NFC. Inserts an audit row in the same transaction for every new manual entry. |
| `perform_check_in(person, club, tag, digest, method)` | Edge Function (service role) | One transaction: verifies tag token hash, tag active and belongs to gym; membership `active` for this gym and not expired; 60-second debounce; for per-visit passes, decrements only on the first billable visit of the Manila day; inserts `check_ins`; returns the result and reason |
| `activate_membership(membership_id, ...)` | Planned webhook | Sets `status = active` and extends `valid_until = max(now, valid_until) + 1 calendar month` (end of day Asia/Manila) |
| `get_member_detail(target)` | Staff or owner through `get-member-detail` | Takes a membership UUID, logs access and returns email, plan, history and a cash preview when eligible |

**Visit day rule:** a visit's day is `(checked_in_at at time zone 'Asia/Manila')::date`. If a `counts_as_visit = true` row already exists for that member, gym, and day, new taps are logged with `counts_as_visit = false`.

---

## RLS summary

| Table | Member | Staff / Owner (own gym) | Clients (anon key) cannot |
|-------|--------|-------------------------|---------------------------|
| `profiles` | Read own; update safe fields (name, unverified phone) | Limited view of their gym's members | Change `phone_verified`, consent fields via arbitrary writes |
| `gyms` | Read joined gym unless revoked | Read own gym; owner can update | Create gyms |
| `gym_staff` | None | Read own row | **Any write** |
| `membership_plans` | Read active plans of their gym unless revoked | Read; **owner** writes | |
| `memberships` | Read own; create own `pending` row only via `start_membership` | Read gym's; status changes only via functions | Set `active`, `valid_until`, or `visits_remaining` directly |
| `payments` | Read own summaries | Audited member detail only | **Any write** |
| `nfc_tags` | None | Read; **owner** writes via function | Read `token_hash` |
| `check_ins` | Read own | Read gym's; live via Realtime | **Any write** |
| `audit_log` | None | Owner can read gym's | **Any write** |

Staff identity is always determined by looking up `gym_staff`, never by a column on `profiles` or a claim the client supplies.

---

## Local-only data (NOT in this database)

Each member has a local SQLCipher database with a random key in platform secure storage.
`workout_sessions` stores the start instant (microseconds since epoch) and elapsed seconds.
`sets` stores the session reference, position, exercise name, reps, kilograms and notes.
Zero kg represents bodyweight. Both tables are written together when the member finishes.

These tables are intentionally absent from Supabase so the gym can never access them.
## Phase 0 local experiment

`supabase/spike/setup.sql` is local test infrastructure outside the migration
chain. It creates `nfc_spike.check_ins` with a random receipt UUID, gym and
tag UUIDs, and a server timestamp. RLS defaults to deny. Clients cannot access
the table or invoke `public.record_spike`. Only the Edge Function uses the
service role to call that RPC. See [device test steps](nfc-spike.md).

The dummy endpoint accepts synthetic IDs with the local anon key. It never
receives the tag token from the app, authenticates no member and grants no
access. Keep this function local and replace it before deployment. The Phase 1
attendance schema and generated web types remain separate.

## Local demo data

The local seed creates **Silog Strength Club** in Quezon City. Sign in with
the local email inbox as Mika Reyes (owner, `mika@gymtara.example`) or Nico
Santos (staff, `nico@gymtara.example`). Bea Cruz (`bea@gymtara.example`) has
no staff access. Existing local demo history retains its original actors.

The fictional plans are ₱850 monthly, ₱350 for five visits and ₱800 for
ten visits. The seed stores prices in integer centavos.

| Member | Membership | Simulated payment |
|---|---|---|
| Lina Garcia (`lina@gymtara.example`) | Silog monthly, active for one calendar month from initial seeding | ₱850 cash recorded by Nico |
| Enzo Lim (`enzo@gymtara.example`) | Silog pass, 8 of 10 visits left | ₱800 PayMongo paid |
| Sam Flores (`sam@gymtara.example`) | Silog 5-visit pass, pending | ₱350 PayMongo pending |

The local seed creates one inactive dummy tag with a discarded random token.
It includes one manual entry for Lina and two billable entries on separate
Manila days for Enzo. Four audit entries cover the three manual check-ins
and the simulated cash payment. Rerunning the seed preserves existing rows,
balances and expiry dates. No payment provider is contacted.

The Phase 0 app still writes only to `nfc_spike.check_ins`. The local physical
sticker was registered separately using only its digest. See [NFC check-in](nfc-check-in.md).

Jules Ramos (`jules@gymtara.example`) starts with no staff role or membership.
Silog uses the gym UUID from the existing NFC sticker. Tag registration and
membership checks remain separate. The local seed skips existing fixture IDs on reruns.

The core migration creates a profile when an Auth user is added. Clients can
edit their own name and unverified phone. Staff can read their assigned gym. Owners can edit it and manage its plans.
Pending and active members can read their gym and its active plans. Revoked
members retain their own membership and payment history. The generated web types exclude the local spike RPC.

From the repository root, apply pending migrations and seed a running local
stack without clearing existing data. Keep the seed local.

```sh
supabase migration up --local
docker exec -i supabase_db_GymTara psql -1 -v ON_ERROR_STOP=1 -U postgres < supabase/seed.sql
supabase test db
```

## Customer and staff accounts

Supabase Auth verifies identity for both apps. The Android client checks the
signed-in user's own gym_staff rows before showing onboarding or member screens.
A failed lookup requires retry. The dashboard requires an owner or staff row.

Use a separate account for each role. Staff assignments take precedence over
old membership records. The member directory omits those records and staff
cannot read their own membership through member_home or member_dashboard.
Database triggers reject member onboarding, membership changes, payments and
visits for staff identities, and reject staff assignments for enrolled customers.
These restrictions apply to the member receiving the service. Staff can still
record payments and visits for customers. Existing history is preserved.

## Staff management

Only owners can call staff_roster, invite_staff and remove_staff_access.
The database derives the gym from gym_staff. Invitations are bound to the
verified address and expire after seven days. my_staff_invitation returns
only the caller's invitation. accept_staff_invitation consumes it and grants
staff in one transaction. The inviter must still be an owner. Enrolled and
onboarded customer identities cannot accept. Only staff assignments matching
the selected creation time can be revoked. Owners cannot be removed here.

private.staff_invitations and private.staff_events have RLS enabled with
no client policies or grants. Invite, accept, cancel and revoke operations
write to staff_events. No invitation email is sent.

## Customer privacy and scan limits

`export_my_data()` and `account_deletion(expected_id, confirmation)` are
authenticated invoker wrappers. Keep `customer_privacy` outside exposed API
schemas. The customer can check status, request review or cancel. An owner
lists and decides pending requests with `deletion_requests` and
`review_deletion`. The private queue is scoped to Silog Strength Club.
The customer must confirm DELETE within seven days of approval and ten
minutes of signing in. Deletion uses a single transaction and cascades from Auth after
dependent rows have been handled. `private.closed_account_totals` keeps
monthly counts and payment amounts outside the dashboard. Individual
dashboard history therefore changes on deletion. Never test removal on a
live member. See [access review](security-review.md) and
[incident response](incident-response.md).

`private.entry_limits` serializes scans per Auth user before tag lookup.
The limit applies across methods and gyms. Manual entry remains separate.

## Phase 6

Keep the internal schemas `gym_reports` and `entrance` outside the API.
The authenticated invoker functions `sandbox_revenue` and `rotating_qr`
use the existing owner role check. The former combines paid receipts
and monthly closed-account aggregates for the single gym. Revisit the
aggregate design before adding gyms. The latter issues random short-lived
codes for active tags. `private.entrance_codes` has RLS and no direct
client access. Expired rows are rejected by server time and removed on
the next issuance. NFC, static QR and rotating QR share the visit ledger.

### Final visit and re-entry

The member dashboard returns `return_today` for active visit passes with a
billable entry today in Manila. The staff list keeps a depleted pass active
through that day. The balance stays at zero. The check-in transaction still
makes the final decision, including revocation and duplicate handling.

## January reliability migration

Profile names and plan names allow up to 80 characters, phone fields up to 32.
These fields reject control characters. The calendar index follows member,
descending timestamp and ascending ID, matching the date-range query without a
gym predicate. The checkout insert trigger runs under the reservation's
membership lock and counts only new checkout starts. Five starts per rolling
minute are allowed. Existing checkout links can still be read. See
[operations](operations.md) for historical validation.
