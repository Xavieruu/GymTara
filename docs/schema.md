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
nfc_tags 1──* check_ins *──1 profiles
gyms 1──* check_ins
gyms 1──* audit_log
```

Members are linked to gyms **only through `memberships`**. Staff are linked to gyms **only through `gym_staff`**.

---

## Tables

### `gyms`
| Column | Type | Notes |
|--------|------|-------|
| `id` | uuid PK | |
| `name` | text, not null | |
| `address` | text | |
| `join_code` | text, unique, not null | Short code/QR payload members use to join |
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
| `visits_included` | integer | Only for `per_visit` |
| `is_active` | boolean | default true |

### `memberships`
A member's relationship with a gym.
| Column | Type | Notes |
|--------|------|-------|
| `id` | uuid PK | |
| `member_id` | uuid FK to `profiles` | |
| `gym_id` | uuid FK to `gyms` | |
| `plan_id` | uuid FK to `membership_plans` | Nullable until a plan is chosen |
| `status` | text | check in (`pending`, `active`, `revoked`) |
| `valid_until` | timestamptz | End of day Asia/Manila; used for monthly plans |
| `visits_remaining` | integer | Only for per-visit passes |

- **"Expired" is not a stored status.** A membership is expired when `valid_until < now()`.
- MVP: unique on (`member_id`, `gym_id`) (one account, one gym).
- Created as `pending` when the member joins a gym.

### `payments`
| Column | Type | Notes |
|--------|------|-------|
| `id` | uuid PK | |
| `membership_id` | uuid FK to `memberships` | |
| `provider` | text | check in (`paymongo`, `cash`) |
| `provider_ref` | text | Provider payment/event id |
| `amount_centavos` | integer | |
| `status` | text | e.g. `pending`, `paid`, `failed`, `cancelled` |
| `paid_at` | timestamptz | |
| `recorded_by` | uuid | Staff user id for cash payments |

Unique on (`provider`, `provider_ref`) to make webhook handling **idempotent**. No card or e-wallet details are ever stored.

### `nfc_tags`
| Column | Type | Notes |
|--------|------|-------|
| `id` | uuid PK | This is the `tag_id` in the payload |
| `gym_id` | uuid FK to `gyms` | |
| `label` | text | e.g. "Main entrance" |
| `token_hash` | text | Hash of the secret token; the raw token is shown once at creation and never stored |
| `is_active` | boolean | default true; deactivate lost/stolen tags |
| `created_at` | timestamptz | |

### `check_ins`
Attendance record. Written only by the check-in function.
| Column | Type | Notes |
|--------|------|-------|
| `id` | uuid PK | |
| `member_id` | uuid FK to `profiles` | |
| `gym_id` | uuid FK to `gyms` | |
| `tag_id` | uuid FK to `nfc_tags` | Null for manual check-ins |
| `checked_in_at` | timestamptz | Server time, default `now()` |
| `source` | text | check in (`nfc`, `qr`, `manual`) |
| `counts_as_visit` | boolean | True only for the first billable visit of the Manila day |

### `audit_log`
Records staff actions on member data. Written only by functions.
| Column | Type | Notes |
|--------|------|-------|
| `id` | uuid PK | |
| `gym_id` | uuid FK to `gyms` | |
| `actor_id` | uuid | Staff user |
| `action` | text | e.g. `view_member_detail`, `cash_payment`, `manual_check_in`, `revoke_access` |
| `target_member_id` | uuid | |
| `created_at` | timestamptz | |

---

## Suggested indexes and constraints

- `check_ins (gym_id, checked_in_at desc)`: live attendance list and reports
- `check_ins (member_id, gym_id, checked_in_at desc)`: debounce and same-day visit lookup
- `memberships (gym_id, status)`
- `payments (membership_id)`
- Foreign keys with sensible `on delete` rules (e.g. payments and check_ins should not silently vanish when a member deletes their account; anonymize instead, per the retention policy)

---

## Server functions (RPCs)

| Function | Who may call | What it does |
|----------|--------------|--------------|
| `join_gym(join_code)` | Authenticated member | Creates a `pending` membership for the gym matching the code |
| `perform_check_in(gym_id, tag_id, token, source)` | Edge Function (service role) | One transaction: verifies tag token hash, tag active and belongs to gym; membership `active` for this gym and not expired; 60-second debounce; for per-visit passes, decrements only on the first billable visit of the Manila day; inserts `check_ins`; returns the result and reason |
| `activate_membership(membership_id, ...)` | Edge Function (webhook / staff cash) | Sets `status = active` and extends `valid_until = max(now, valid_until) + 1 calendar month` (end of day Asia/Manila) |
| `get_member_detail(member_id)` | Edge Function for staff | Returns sensitive fields and writes an `audit_log` row |

**Visit day rule:** a visit's day is `(checked_in_at at time zone 'Asia/Manila')::date`. If a `counts_as_visit = true` row already exists for that member, gym, and day, new taps are logged with `counts_as_visit = false`.

---

## RLS summary

| Table | Member | Staff / Owner (own gym) | Clients (anon key) cannot |
|-------|--------|-------------------------|---------------------------|
| `profiles` | Read own; update safe fields (name, unverified phone) | Limited view of their gym's members | Change `phone_verified`, consent fields via arbitrary writes |
| `gyms` | Read the gym they have a membership with | Read own gym; owner can update | Create gyms |
| `gym_staff` | None | Read own row | **Any write** |
| `membership_plans` | Read active plans of their gym | Read; **owner** writes | |
| `memberships` | Read own; create own `pending` row only via `join_gym` | Read gym's; status changes only via functions | Set `active`, `valid_until`, or `visits_remaining` directly |
| `payments` | Read own | Read gym's (limited) | **Any write** |
| `nfc_tags` | None | Read; **owner** writes via function | Read `token_hash` |
| `check_ins` | Read own | Read gym's; live via Realtime | **Any write** |
| `audit_log` | None | Owner can read gym's | **Any write** |

Staff identity is always determined by looking up `gym_staff`, never by a column on `profiles` or a claim the client supplies.

---

## Local-only data (NOT in this database)

Stored in SQLite on the member's phone, encrypted:
`workout_sessions`, `exercises`, `sets`, `personal_records`, `settings`.

These tables are intentionally absent from Supabase so the gym can never access them.