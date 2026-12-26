# GymTara: Project Plan (v2)

A solo side project: a **mobile app for gym members** and a **web dashboard for gym owners/staff**, connected through one shared backend. Members tap their phone on an NFC tag at the gym entrance to check in. The gym records attendance only. Workout tracking stays on the member's phone.

> **v2 changes:** honest NFC threat model, offline queue removed from MVP, roles moved to a separate table, "visit" defined, audit logging via functions, gym/tag setup flow, payment and time-handling details, edge-case behavior, minors/age gate, testing and environments, and a smaller MVP with an NFC spike first.

---

## 0. Assumptions (change these if wrong)

| # | Assumption | Impact if wrong |
|---|------------|-----------------|
| A1 | Development and testing happen on an **Android phone first**. iPhone is a later check. | If iPhone is needed early, plan for an Apple Developer account (see section 14). |
| A2 | **No custom domain** for the MVP. The tap does not auto-launch the app; the member opens the app and presses "Tap to check in." | With a domain, add app links (Phase 6) so a tap can launch the app directly. |
| A3 | GymTara serves **Silog Strength Club** only. | One location, one dashboard and direct enrollment. |
| A4 | Members are **18+** in the MVP. | Under-18 members need parental consent flow (section 10.6). |
| A5 | Payments are **sandbox only**, plus a **cash at the front desk** option recorded by staff. | Going live needs provider business verification. |

---

## 1. Goals

- Practice full-stack planning and design with a project that could realistically be used in a real gym.
- Contactless check-in via NFC, with a QR fallback.
- Strong separation of data: **the gym sees attendance and membership; it never sees workout data.**
- Online payments for membership plans (sandbox mode for now).

### Non-goals (for the first version)
- Multi-gym accounts or self-service gym onboarding.
- Real-money payments.
- Phone acting as an NFC card (HCE). Not practical on iPhone.
- Offline check-in (see section 6 for why).
- Class or trainer booking, check-out tracking, charts and badges.

---

## 2. Users and Roles

| Role | Platform | What they do |
|------|----------|--------------|
| **Member** | Flutter mobile app | Sign up, verify, join the gym, pay, tap in, track workouts, view membership |
| **Gym staff** | React web dashboard | View live attendance, look up members, record cash payments |
| **Gym owner** | React web dashboard | Everything staff can do, plus manage plans, staff accounts, NFC tags, reports |

Roles live in a **separate `gym_staff` table**, not on the user's profile (see section 7).

---

## 3. Tech Stack

| Layer | Choice | Notes |
|-------|--------|-------|
| Mobile | **Flutter** (Dart) | Riverpod, `supabase_flutter`, `nfc_manager`, `drift` or `sqflite` (local DB), `flutter_secure_storage`, `mobile_scanner` (QR fallback), `app_links` (payment return), `fl_chart` (Phase 2) |
| Web | **React + Vite + Tailwind CSS** | `@supabase/supabase-js`, React Router, TanStack Query, Recharts |
| Backend | **Supabase** | Postgres, Auth, Row Level Security, Edge Functions (Deno/TypeScript), Realtime |
| Payments | **PayMongo test mode** (GCash/Maya) | Sandbox only. See section 8 |
| NFC hardware | **NTAG215 stickers/cards** | Cheap, widely supported. Upgrade path: NTAG 424 DNA |

**Why Supabase fits:** Postgres gives you real relational design (good for your database coursework), Row Level Security enforces the privacy rules at the database level, and Edge Functions give you a safe place for server-side logic (check-in validation, payment webhooks, audit logging).

---

## 4. System Architecture

```
 ┌──────────────────┐          ┌────────────────────────────┐          ┌───────────────────┐
 │  Flutter App     │  HTTPS   │         Supabase           │  HTTPS   │  React Dashboard  │
 │  (Member)        │◄────────►│  Auth · Postgres · RLS     │◄────────►│  (Staff / Owner)  │
 │                  │          │  Edge Functions · Realtime │          │                   │
 │  Local SQLite    │          └─────────────┬──────────────┘          └───────────────────┘
 │  (workouts only) │                        │ webhook
 └────────▲─────────┘                        ▼
          │ tap                     ┌─────────────────┐
   ┌──────┴──────┐                  │ PayMongo (test) │
   │  NFC Tag    │                  └─────────────────┘
   │ at entrance │
   └─────────────┘
```

**Key idea:** the phone is the reader. The NFC tag is passive and only holds identifying data. All decisions (is this member allowed in?) are made by the **server**, never by the tag or the app alone.

---

## 5. Core Flows

### 5.1 Sign up, joining the gym, and verification
1. Member signs up with **Google** or **email + password**.
2. Email registration uses a six-digit verification code. Google sign-in uses the provider-confirmed email when configured.
3. The verified member chooses a unique username, confirms once that they are **18 or older** and accepts the [privacy notice](docs/privacy-notice.md). The server records the current version and acceptance time.
4. In Phase 2, the member chooses **Start membership**. The server creates or returns their pending membership at Silog without a code or gym selection.
5. Member picks a plan and pays (sandbox) or pays cash at the front desk.
6. Membership becomes `active`; the member can now tap in.

> **Phone OTP note:** Supabase phone auth needs an SMS provider (e.g. Twilio), which costs money per SMS. For development, use Supabase's test phone numbers/OTPs. If SMS cost becomes a problem, fall back to **email OTP** for the MVP and keep phone verification as a stretch feature.

### Staff dashboard access

Existing staff and owner accounts request a one-time email code. The web app
checks the signed-in user's role in `gym_staff` before opening `/dashboard`. The local demo shows the ten most recent attendance
entries with Realtime updates and manual refresh.

### 5.2 Tap-to-check-in
1. Member opens the app and presses **Tap to check in** (A2), then holds the phone to the NFC tag at the entrance.
2. App reads the tag payload (section 9.2): `gym_id`, `tag_id`, and a `token`.
3. App calls the `check-in` Edge Function with the user's auth token and the tag data.
4. The function calls a single **Postgres function (RPC)** that runs in one transaction and verifies:
   - valid session and valid tag (token matches the stored hash) for this gym,
   - the member has an `active` membership for **this gym** that has not expired,
   - the tap is not a duplicate within a short **debounce window** (60 seconds) to prevent double-reads,
   - for per-visit passes: this is the member's first billable visit of the day (section 5.5).
5. On success, it inserts a `check_ins` row and returns `{ ok: true, status, valid_until, visits_remaining }`.
6. App shows a success screen. The staff dashboard shows the check-in live via Realtime.
7. **Target latency: under 2 seconds** from tap to result. Keep the function small, avoid extra network hops, and show an immediate "Checking..." state so cold starts don't feel broken.

**Fallback:** if NFC fails or the phone doesn't support it, the member scans a **QR code** at the entrance that carries the same payload as the tag.

### 5.3 Workout tracking (local only)
- Member logs sessions: exercises, sets, reps, weight, notes.
- Stored in **local SQLite on the phone**. Never sent to the gym's database.
- Members can opt into an unencrypted JSON export. Encrypted backup remains a future feature.
- Progress charts, personal records, rest timer, and streaks are computed locally (Phase 2).

### 5.4 Payments (sandbox) and cash

**Online (sandbox):**
1. Member selects a plan in the app.
2. App calls the `create-payment` Edge Function, which creates a PayMongo payment (GCash/Maya) in test mode and returns a redirect URL.
3. App opens the provider page. GCash/Maya redirect **out of the app**, so the payment is configured with a **return deep link** (e.g. `gymtara://payment-return`) that brings the member back and shows "Checking payment...".
4. PayMongo sends a **webhook** to `payment-webhook`, which verifies the signature, records the payment, and activates or extends the membership.
5. The app never decides that a payment succeeded. Only the webhook does. On return, the app just refreshes membership status (poll for a few seconds).

**Cash at the front desk:**
- Real gyms take cash. Staff use a **"Record cash payment"** action in the dashboard, which calls the `staff-activate-membership` Edge Function.
- The function checks the caller is staff/owner of that gym, writes a `payments` row with `provider = 'cash'`, and activates/extends the membership. It also writes an audit log entry.

### 5.5 Membership types and visit rules
- **Monthly plan:** extends the membership by **one calendar month** (e.g. Jan 31 renewals clamp to the month's last day). Unlimited visits.
- **Per-visit pass:** stores `visits_remaining`.
- **Definition of a visit:** one **billable visit per calendar day** (Philippine time) per gym. The first successful tap that day decrements the pass. Later taps the same day are still logged (`counts_as_visit = false`) so a member who steps out and comes back is not charged again or blocked.
- Per-visit passes always require an online check-in (the decrement happens server-side).

### 5.6 Renewal and expiry
- **Renewal stacking:** new `valid_until = max(now, current valid_until) + 1 calendar month`, so renewing early never wastes remaining days.
- **Expiry is computed, not stored as a job:** a membership counts as expired when `valid_until < now()`. No cron job is needed for correctness. Optionally use `pg_cron` or a scheduled Edge Function later to send reminders (Phase 2).
- `valid_until` is set to the **end of the day in Asia/Manila** (23:59:59 PHT), not mid-afternoon on the payment time.

---

## 6. Offline Behavior (decision, revised)

**Decision: check-in is online-only for the MVP. No offline queue.**

Why the earlier "offline queue" idea was dropped:
- The tag payload is static, so someone could read it once, then submit queued check-ins from home with fake timestamps. The server can't prove they were at the gym.
- Per-visit passes can't be safely decremented offline.

What the app does instead:
- Cache the member's membership status and expiry locally so the membership screen still works without internet.
- At tap time with no internet, show a clear message: "No connection. Check-in needs internet. Ask the front desk."
- Staff can use a **manual check-in** button in the dashboard as the backup when a member's phone has no data.

**Possible later version:** an offline queue, but every such record is flagged `offline_sync` and **unverified** in the dashboard for staff to review.

---

## 7. Database Design (Supabase / Postgres)

Server-side tables (nothing about workouts). Money is stored as **integer centavos**. Timestamps are `timestamptz` (stored in UTC; displayed and expiry-computed in Asia/Manila).

| Table | Key columns |
|-------|-------------|
| `gyms` | `id`, `name`, `address`, `created_at` |
| `gym_staff` | `gym_id`, `user_id`, `role` (`staff` / `owner`), `created_at`. Unique on (`gym_id`, `user_id`) |
| `profiles` | `id` (= auth user id), `username`, `full_name`, `phone`, `phone_verified`, `age_confirmed_at`, `consent_version`, `consent_at`, `created_at`. **No role and no gym_id here.** |
| `membership_plans` | `id`, `gym_id`, `name`, `type` (`monthly` / `per_visit`), `price_centavos`, `visits_included`, `is_active` |
| `memberships` | `id`, `member_id`, `gym_id`, `plan_id`, `status` (`pending` / `active` / `revoked`), `valid_until`, `visits_remaining`, `archived_from`. Each member has at most one membership |
| `payments` | `id`, `membership_id`, `provider` (`paymongo` / `cash`), `provider_ref`, `amount_centavos`, `status`, `paid_at`, `recorded_by` (staff id for cash) |
| `nfc_tags` | `id`, `gym_id`, `label` (e.g. "Main entrance"), `token_hash`, `is_active`, `created_at` |
| `check_ins` | `id`, `member_id`, `gym_id`, `tag_id`, `checked_in_at`, `source` (`nfc` / `qr` / `manual`), `counts_as_visit` |
| `audit_log` | `id`, `gym_id`, `actor_id`, `action`, `target_member_id`, `created_at` |

Notes:
- "Expired" is not a stored status; it is derived from `valid_until`.
- `profiles.role` was removed on purpose: if RLS ever let users update their own profile, they could have promoted themselves. Staff status comes only from `gym_staff`, which clients cannot write to.

**Row Level Security (RLS) rules, summarized:**
- A member can read only **their own** profile, memberships, payments, and check-ins. Members can update only safe profile fields (name, phone before verification).
- Staff/owner (via `gym_staff`) can read memberships and check-ins **only for their own gym**.
- Staff dashboard list views use a **limited view** (username, name, member code, membership status, last check-in). Sensitive fields (phone, email, payment details) are only available through the audited function in section 10.4.
- Only owners can edit plans, tags, and `gym_staff`.
- Clients cannot insert into `check_ins`, `payments`, `memberships` (beyond creating their own `pending` row via a function), `gym_staff`, or `audit_log`. Only Edge Functions (service role) can.

**Local (phone) tables, SQLCipher:** `workout_sessions`, `sets`, `routines`, `favorites` and `draft`. Each set stores its exercise name. Personal records and streaks are derived locally from saved workouts.

---

## 8. Payments: What "Sandbox" Means

A **sandbox** (also called test mode) is a fake environment provided by the payment company. You get test API keys, the whole payment flow works like the real thing (checkout screen, webhook, success/failure), but **no real money moves**. When you're ready to go live, you swap test keys for live keys and complete the provider's business verification.

Rules:
- PayMongo test keys only. Never commit keys; store them as Supabase secrets.
- Prices are integer centavos in the database; format as pesos only in the UI.
- Handle failed, cancelled, and duplicate webhook events (webhooks can arrive twice, so make the handler **idempotent** using `provider_ref`).

---

## 9. NFC Design

### 9.1 Tag payload
NDEF text record on an NTAG215:

```
gymtara:v1:<gym_id>:<tag_id>:<token>
```

- `token` is a long random string generated when the owner registers the tag. The database stores only its **hash** (`token_hash`).

### 9.2 Threat model (honest version)

| Threat | Reality | Mitigation |
|--------|---------|------------|
| Someone forges a tag for the gym without ever reading a real one | Blocked: they can't guess the token | Unguessable token, hash comparison on the server |
| Someone reads a real tag with their phone and copies it or shares the payload | **Possible.** A static NTAG can't prevent copying | The tapper must still be a **logged-in member with an active membership**, a cooldown/debounce exists, and staff can see every check-in. A non-member with a copied tag gets nothing |
| A member shares the payload with a friend (remote check-in from home) | Possible with static tags | Optional **rotating QR on a front-desk screen** (changes every 30 to 60 seconds), or upgrade to **NTAG 424 DNA**, which produces a unique signed code on every tap |
| Stolen/lost tag | Possible | Owner deactivates the tag in the dashboard (`is_active = false`) and writes a new one |

The static token only proves "this came from a tag the gym registered," not "the person is physically at the gym." Real proof of presence needs rotating codes (QR) or NTAG 424 DNA. For a student prototype, the static tag plus account check is acceptable as long as this is documented.

### 9.3 Gym and tag setup
- **Gym creation (MVP):** local development uses Silog Strength Club and its owner from `supabase/seed.sql`. No self-service onboarding.
- **Tag registration:** the owner clicks **Add tag** in the dashboard. The function generates `tag_id` and `token`, stores the hash, and shows the payload string once.
- **Writing the physical tag:** write that string to the NTAG215 with a free NFC writing app on Android (e.g. NFC Tools), or a hidden developer screen in the Flutter app using `nfc_manager`. (Web NFC only works on Android Chrome and is not relied on.)
- **Lock the tag** after writing so nobody can overwrite it.
- **Enrollment** uses no QR code. QR is reserved for check-in fallback.

---

## 10. Security and Data Privacy

### 10.1 Authentication and sessions
- Google OAuth and email sign-in via Supabase Auth.
- Local email OTP expires after ten minutes with a 60-second resend interval. SMS remains optional.
- Short-lived access tokens; refresh tokens kept in `flutter_secure_storage` (Keychain/Keystore) on mobile.
- Role checks enforced in the database (RLS and `gym_staff`), not just in the UI.

### 10.2 Check-in integrity
- See section 9.2 for the threat model.
- Server-side timestamps (never trust the phone's clock).
- Rate limiting on the `check-in` endpoint.
- Optional: device binding (one or two registered devices per member).

### 10.3 Data separation (privacy by design)
- The gym only receives: identity, membership status, and attendance records.
- Workout data **never leaves the device** unless the member explicitly exports it.
- Local database encrypted (e.g. SQLCipher, or an encrypted file with a key in secure storage).

### 10.4 Staff access and audit logging
- Postgres does not log which rows were read, so **audit logging has to be done in code**.
- Member detail views (full phone, email, payment history) go through an **Edge Function or RPC** (`get-member-detail`) that records an `audit_log` row (who viewed which member, when) before returning data.
- Manual check-ins, cash payments, and access revocations also write `audit_log` rows.

### 10.5 Transport, storage, and secrets
- HTTPS everywhere; Supabase encrypts data at rest.
- No card or e-wallet details stored. The payment provider handles them. Only a reference ID and status are saved.
- API keys and webhook secrets stored in Supabase secrets, never in the repo or the client apps.
- Webhook signature verification on all payment events.
- Clients use only the Supabase **anon key**. The service role key lives only in Edge Functions.

### 10.6 Philippine Data Privacy Act of 2012 (RA 10173)
- **Transparency:** a clear privacy notice explaining what is collected (name, email, phone, attendance, payment status), why, and who can see it.
- **Consent:** explicit consent screen at signup; store `consent_version` and `consent_at`.
- **Data minimization:** collect only what's needed; no workout data on the server.
- **Data subject rights:** members can view their data, correct it, **export it, and delete their account** (with legal retention limits for payment records).
- **Retention policy:** review attendance after 12 months and payment and audit records after 24 months. Require manual review before purging and owner approval before customer deletion.
- **Access control and audit:** staff access limited to their gym, with audit logging (section 10.4).
- **Breach readiness:** a short incident-response checklist (who to notify, what to document).
- **Minors:** gyms often have members under 18. The MVP uses an **18+ confirmation** after verification (`age_confirmed_at`). Supporting minors later would need parent/guardian consent and extra safeguards. Have this reviewed if the app ever goes beyond a school project; this plan is not legal advice.

---

## 11. Edge Cases and Expected Behavior

| Situation | Behavior |
|-----------|----------|
| Membership expired | Deny. Message: "Your membership expired on <date>. Renew in the app." Include a Renew button |
| Membership pending (unpaid) | Deny. "Complete payment to activate." |
| Per-visit pass has 0 visits left | Deny. "No visits left. Buy a new pass." |
| Unexpected gym ID in payload | Deny. "Invalid tag. Ask the front desk." |
| Tag unknown, inactive, or token invalid | Deny. "Invalid tag. Ask the front desk." No details leaked |
| Membership revoked / account suspended | Deny. "Contact the gym." |
| Second tap the same day | Allow and log with `counts_as_visit = false`. No extra charge |
| Double tap within 60 seconds | Return the earlier success; don't create a duplicate row |
| NFC off or unsupported | Show a prompt to enable NFC, and offer the QR fallback |
| No internet | "Check-in needs internet." Staff can use manual check-in |
| Payment webhook delayed | App shows "Payment processing" and refreshes; never grants access on its own |
| Duplicate webhook | Ignored via idempotency on `provider_ref` |

---

## 12. Features

### MVP (build first, trimmed)
- Member signup/login (Google or email), age confirmation and consent, phone OTP (or email OTP fallback)
- Start membership directly at Silog
- **One monthly plan**, sandbox payment, plus staff-recorded cash payment
- NFC tap check-in and QR fallback
- Membership status screen (active, expiry, days left)
- Basic local workout logging (exercise, sets, reps, weight)
- Admin web: login, live attendance reports, audited member history, owner enrollment and reversible archives, plan management, tag management

### Phase 2
- Per-visit passes
- Workout history, personal records, progress charts, rest timer, streaks
- Admin reports: daily/weekly attendance, peak hours, revenue (sandbox)
- Local Android expiry reminders are available. Remote push delivery is pending.
- Staff manual check-in and access revoke polish

### Stretch ideas
- Rotating QR at the front desk; NTAG 424 DNA tags
- Offline queue with "unverified" flags
- Optional "busy now" estimate based on check-ins in the last 90 minutes (there is no check-out, so this is only an approximation)
- App links with a custom domain so a tap launches the app
- Guest/day passes, encrypted cloud backup, under-18 members with guardian consent

---

## 13. Project Structure

```
gymtara/
├── plan.md
├── supabase/
│   ├── migrations/          # SQL: tables, RLS policies, RPCs
│   ├── tests/               # RLS and RPC tests
│   └── functions/
│       ├── check-in/
│       ├── create-payment/
│       ├── payment-webhook/
│       ├── staff-activate-membership/
│       └── get-member-detail/
├── web/                     # React + Vite + Tailwind (admin dashboard)
│   └── src/
└── mobile/                  # Flutter app
    └── lib/
        ├── features/        # auth, checkin, membership, workouts, payments
        ├── core/            # supabase client, nfc service, local db, theme
        └── main.dart
```

---

## 14. Environments and Testing

### Environments
- **Dev and prod are separate.** Use the Supabase CLI to run a local stack for development, plus a separate hosted project for demo/prod. Keep migrations in the repo so both match.
- Keys per environment, stored as secrets. Test-mode PayMongo keys in dev and demo.

### Testing
- **RLS tests:** SQL/pgTAP scripts proving a member cannot read another member's data, staff cannot browse private profiles, and nobody can write to `gym_staff`, `check_ins`, or `payments` from the client.
- **Edge Function tests:** unit tests (Deno) for `check-in` rules (expired, wrong gym, duplicate, per-visit day rule), and webhook idempotency.
- **Flutter:** widget tests for the check-in result screens; unit tests for local workout logic.
- **Manual device checklist:** NFC on/off, no internet, expired membership, wrong-gym tag, payment return deep link, QR fallback.
- **Latency check:** time the tap-to-result flow against the 2-second target.

### Platform notes
- **Android first** (A1). NFC reading is straightforward with `nfc_manager`.
- **iPhone:** reading NFC tags works in-app, but real-device NFC needs the Core NFC capability. As far as I know this requires a **paid Apple Developer account**; verify before committing to iPhone testing.

---

## 15. Roadmap

| Phase | Focus | Outcome |
|-------|-------|---------|
| 0 | Setup and **NFC spike** | Supabase project, repo, both apps boot. **Spike:** write a tag, read it in Flutter, call a dummy function, see a row in `check_ins` (the riskiest part, so prove it first) |
| 1 | Auth and data model | Signup/login, phone/email verification, consent and age gate, `gym_staff`, RLS basics and tests |
| 2 | Plans and payments | Plans CRUD (web), direct enrollment, sandbox payment with return deep link, webhook, cash payment, membership activation |
| 3 | NFC check-in | Tag registration and writing, `check-in` RPC and function, QR fallback, live attendance on web, edge-case messages |
| 4 | Local tracking | SQLite schema, workout logging UI, history |
| 5 | Privacy and hardening | Data export/delete, audit log, RLS review, rate limits, retention policy |
| 6 | Polish and extras | Per-visit passes, charts, reminders, optional app links and rotating QR, demo script |

---

## 16. Risks and Open Questions

- **iPhone NFC and developer account:** see section 14.
- **Tag copying:** accepted for the prototype; mitigations in section 9.2.
- **SMS cost** for phone OTP: use test numbers or switch to email OTP.
- **Latency:** Edge Function cold starts could break the 2-second target; measure early in the spike.
- **Local-only workouts** are lost if the phone is lost: optional encrypted backup in a later phase.
- **Web local storage** is unreliable, so the web app is admin-only and holds no personal tracking data.
- **Scope:** two apps, a backend, payments, and NFC is large for one person. The trimmed MVP is the first deliverable; everything else is optional.
- To decide later: grace period after expiry, whether to buy a domain.

---

## 17. Next Steps

1. Answer or confirm the assumptions in section 0 (Android vs iPhone, domain).
2. Create the Supabase project (local CLI plus one hosted) and write the first migration (tables from section 7 plus RLS).
3. Buy 2 to 3 NTAG215 stickers and run the **Phase 0 NFC spike**.
4. Scaffold `web/` and `mobile/`, confirm both sign in through Supabase, then continue down the roadmap.

### Phase 8 workout library

The customer app bundles English exercise metadata and instruction steps.
It does not fetch media. The catalog is shared, while routine names,
ordered exercise lists and logged sets are local to the signed-in member.
The workout timer starts when a member starts a routine. Only explicitly
logged sets become history. See the [mobile guide](mobile/README.md#exercise-data).

### Phase 9 workout enhancements

The offline library supports favorites, recently logged movements and illustrated
template exercises. The set editor shows prior performance. Members can customize
five templates, resume a draft and review the totals after saving. See the
[mobile guide](mobile/README.md#resume-a-workout) for storage and rollback details.

### Phase 10 member and staff experience

Both clients default to white and save a local dark mode preference in Settings. The Android home screen links to an
unfinished session and counts unique gym days this week. The staff dashboard
uses a desktop sidebar and compact navigation for phones. Only owners see
Revenue and Staff. See the [release checks](docs/test-checklist.md).

### Phases 11–15 · Android and web prototype

11. Recover interrupted local saves and guide members through reminder permissions.
12. Match check-in prompts to membership dates, remaining visits and same-day returns. Postgres makes the final decision.
13. Highlight the busiest attendance interval and allow owners to inspect monthly receipts.
14. Check permission boundaries, reject offline staff confirmations and reduce the initial dashboard bundle.
15. Verify the signed Android release and deployed routes, then run the [single test pass](docs/build-15.md).

Online checkout, iOS and remote push remain separate work. Public release also requires the operational checks in the [release checklist](docs/test-checklist.md).
