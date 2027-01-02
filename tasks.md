# tasks.md

Working checklist for GymTara. Pick **one task at a time**, finish it, check the box, then update this file.

**Current phase: 3 (NFC check-in)**

PayMongo is postponed. Cash activation is available for local testing.

Phase 1 follow-up: hosted Android redirect allowlisted. [Google provider setup](docs/cloud.md#google-sign-in-for-android-members) and live login testing are pending.

**Definition of done (every task):** works as described, lint/analyze/build/tests pass for the touched parts, no secrets committed, docs updated if behavior changed, privacy rules in `CLAUDE.md` still hold.

Legend: `[ ]` not started, `[~]` in progress, `[x]` done

---

## Phase 0: Setup and NFC spike
Goal: prove the riskiest part (NFC + server call) end to end before building the rest.

- [x] Create GitHub repo `gymtara` with the folder layout from `structure.md`
- [x] Add `.gitignore`, `README.md`, and `.env.example` files (empty values)
- [x] Install tools: Flutter, Node, Supabase CLI, Docker (for local Supabase)
- [x] Create local Supabase stack (`supabase init`, `supabase start`)
- [x] Create a hosted Supabase project for demo/prod
- [x] Scaffold `web/` (Vite + React + Tailwind) and confirm it runs
- [x] Scaffold `mobile/` (Flutter) and confirm it runs on an Android phone
- [x] Buy 2 to 3 NTAG215 stickers/cards
- [x] **Spike:** write a test payload (`gymtara:v1:<gym_id>:<tag_id>:<token>`) to a tag ([Android test steps](docs/nfc-spike.md), write confirmed by developer)
- [x] **Spike:** read the tag in Flutter with `nfc_manager` and parse the payload (confirmed on Android 14)
- [x] **Spike:** call a dummy `check-in` Edge Function and insert a row in `nfc_spike.check_ins` (physical receipt and both IDs verified)
- [x] **Spike:** measure tap-to-result time against the 2-second target ([209 ms on local Supabase](docs/nfc-spike.md#results))

## Phase 1: Auth and data model
- [x] Migration: core tables (`gyms`, `gym_staff`, `profiles`)
- [x] Migration: membership tables (`membership_plans`, `memberships`, `payments`)
- [x] Migration: check-in tables (`nfc_tags`, `check_ins`, `audit_log`)
- [x] Migration: RLS policies for all nine application tables
- [x] RLS tests (core, membership and attendance tests in `supabase/tests/`, member cannot read others; staff limited to own gym; clients cannot write protected tables)
- [x] `seed.sql`: [one fictional gym, accounts, plans, memberships and payments](docs/schema.md#local-demo-data)
- [x] Mobile: email signup, password login, secure session restore and logout (Android emulator)
- [~] Mobile: Google login (provider and callback wired, live OAuth credentials and round trip pending)
- [x] Mobile and web: unique usernames, editing from Home and payment lookup by username
- [x] Mobile: age (18+) confirmation and consent screen (store `consent_version`, `consent_at`)
- [x] Mobile: email OTP fallback via local inbox (phone stays unverified)
- [x] Web: staff/owner email code login with route guard based on `gym_staff` ([demo instructions](web/README.md))
- [x] Generate types (`supabase gen types`) into `web/src/types/database.ts` (all nine application tables, local spike RPC excluded)

## Phase 2: Plans and payments
- [x] Web: [membership plan management](web/README.md#membership-plans) (owner writes, staff read only)
- [x] RPC/function: `start_membership()` creates a pending membership for the authenticated member at Silog
- [x] Mobile: start membership directly after onboarding
- [x] Mobile and RPC: choose an active plan, keep access pending and allow changes until payment starts
- [x] Edge Function: [`create-payment`](docs/sandbox-checkout.md) (test keys only, simulated provider verified)
- [ ] Confirm hosted checkout and return URLs with the PayMongo sandbox
- [ ] Mobile: payment flow with return deep link (`gymtara://payment-return`) and status polling
- [ ] Edge Function: `payment-webhook` (verify signature, idempotent via `provider_ref`, activate/extend membership)
- [x] Renewal logic: `max(now, valid_until) + 1 calendar month`, expiry at end of day Asia/Manila
- [x] Edge Function: `staff-activate-membership` (cash payment, audit logged)
- [x] Web: "Record cash payment" action, member search, status filters and receipts
- [x] Mobile: member code, payment history and automatic refresh after cash activation
- [x] Mobile: membership status on home (expiry, days left, visit balance and recent check-ins)
- [ ] Tests: webhook idempotency, failed/cancelled payments

## Phase 3: NFC check-in
- [x] Web: register NFC tag (generate `tag_id` + `token`, store hash, show payload once) and deactivate tag
- [x] Document tag writing and locking steps in `docs/`
- [x] Postgres function `perform_check_in` (single transaction; all rules from `plan.md` 5.2 and 5.5)
- [x] Edge Function `check-in` (thin wrapper around the RPC)
- [x] Tests: expired, pending, invalid gym ID, invalid token, duplicate within 60 seconds, second tap same day
- [x] Mobile: "Tap to check in" screen with NFC session handling
- [x] Mobile: results for NFC checks, duplicate taps, denials and connection failures
- [x] Mobile: QR fallback scanner
- [x] Web: live attendance list via Realtime
- [x] Web: manual check-in (staff, audit logged)
- [ ] Manual device test pass (see [NFC test steps](docs/nfc-check-in.md))

### Member navigation
- [x] [Member tabs](mobile/README.md#member-navigation), digital pass and center NFC action
- [x] Progress calendar, weekly attendance and visit filters in Manila time
- [x] Profile with username editing, membership, receipts and sign-out

## Phase 4: Local workout tracking
- [x] Local SQLite schema with encryption (`core/local_db/`)
- [x] Workout logging UI (exercise, sets, reps, weight, notes)
- [x] Workout history list
- [x] Flutter source check: nothing under `features/workouts/` references Supabase or HTTP
- [x] Tests for local workout logic

## Phase 5: Privacy and hardening
- [x] Privacy notice text in `docs/privacy-notice.md` and shown in the app
- [x] `get-member-detail` function with audit logging; limited view for list screens
- [x] Member data export and account deletion
- [x] Retention policy documented (attendance, payments)
- [x] Rate limiting on `check-in` and OTP
- [x] Full RLS review; run the security checklist
- [x] Incident-response checklist in `docs/`

## Phase 6: Polish and extras
- [x] Per-visit passes (one billable visit per day, Asia/Manila)
- [x] Session timer, set counter and adjustable rest countdown
- [x] Progress charts, personal records and streaks
- [x] Attendance reports by day, week, month and year with per-member history
- [x] Owner enrollment, name edits and reversible membership archives
- [x] Sandbox revenue reports
- [x] Opt-in Android expiry reminders from the latest membership sync
- [ ] Remote push delivery if a messaging service is selected
- [x] Optional: rotating QR at the front desk
- [ ] Optional: verified app links when a domain is available
- [x] Demo script and final README

---

## Phase 7: Stabilization
- [x] [Prioritized review](docs/stabilization.md) and fixes for pass status, QR recovery, reminder scheduling, accessibility and workout progress
- [ ] Complete the [physical-device and hosted checks](docs/test-checklist.md) before release

## Phase 8: Workout experience
- [x] Offline exercise library with muscle and equipment filters, search and English instructions
- [x] Pick a library movement or enter a custom exercise when logging a set
- [x] Save, reorder, edit, delete and start encrypted per-member routines
- [x] Include routines in opt-in workout exports

## Phase 9: Workout enhancements
- [x] Show the previous saved reps and weight while logging a matching exercise
- [x] Summarize each finished workout with duration, sets, reps, exercise count and load
- [x] Add five editable templates and original movement diagrams for all 11 template exercises
- [x] Support favorites and recently logged movements in the offline library
- [x] Resume or discard encrypted per-member drafts across restarts
- [x] Include favorites and drafts in optional workout exports
- [ ] Complete the Build 8 [physical phone checks](docs/test-checklist.md)

## Phase 10: Member and staff experience
- [x] White default and local dark mode setting on Android and the staff dashboard
- [x] Contextual help for optional guidance, grouped Android controls and responsive web dialogs
- [x] Responsive staff navigation, keyboard shortcut to content and attendance refresh feedback
- [x] Home shortcut for unfinished workouts and count of distinct gym days this week
- [x] Loading feedback, tab transitions, haptics for tab changes and set logging
- [ ] Physical phone and signed-in hosted checks in the [release checklist](docs/test-checklist.md)

## Phase 11 · Android reliability
- [x] Preserve local workout logging during membership fetch failures, recover transient draft errors and suppress stale rest alerts.
- [x] Offer a shortcut to Android settings after a denied reminder request.

## Phase 12 · Membership reliability
- [x] Align Home and the center check-in control with the server-reported expiry and visit balance. Cover renewal, top-up and same-day returns.
- [x] Run the transactional membership, cash, duplicate, overnight and revocation checks locally.

## Phase 13 · Reports
- [x] Direct Revenue route, owner monthly selection, receipt totals and busiest attendance intervals.

## Phase 14 · Regression and performance
- [x] Guard against queued staff changes, run role and permission tests, audit web production dependencies and split the initial web bundle.
- [x] Run the Android, web and local database regression suites.

## Phase 15 · Prototype release
- [x] Sign and install Build 15, verify hosted sign-in routing and prepare the [one-pass test](docs/build-15.md).
- [ ] Complete the hands-on test and record any issues before public release.

## Build 16 · Member feedback
- [x] Narrow exercise equipment and muscle filters in both directions.
- [x] Bundle credited exercise illustrations, original sketches and primary target diagrams.
- [x] Verify monthly cross-method duplicate handling with rotating QR and expose check-in seconds in the dashboard.
- [ ] On Android, choose Biceps and confirm Bosu ball disappears, then clear and reverse the selection. Tap a Barbell curl image to zoom.
- [ ] Try QR followed by NFC within 10–20 seconds and confirm one attendance row. The first valid scan records an actual entry.

## Notes and blockers

- 2026-12-23, Phase 6. Passed 339 pgTAP checks, 46 Flutter tests and 30 web tests. Verified Android build 5 signing, emulator reminder scheduling, renewal and cancellation, and the live dashboard bundles. Physical camera and NFC checks on the new version are pending. [Demo walkthrough](docs/demo.md)

- 2026-12-21, local check-in verification. Flutter analysis, Android debug build,
  36 Flutter tests, web lint/build, 26 web tests and 248 database checks passed.
  QR followed immediately by NFC retained one QR receipt and charged one visit
  in the database tests. No phone was connected. Physical NFC, camera scanning
  and live dashboard refresh remain unverified. Follow the [device steps](docs/nfc-check-in.md).

- 2026-12-17, Android 14 emulator. Verified local email signup, rejected incorrect code, accepted inbox code, restored incomplete and complete onboarding, rejected wrong password, signed back in, recovered after a disconnected profile fetch, and confirmed logout survived restart. [Device instructions](mobile/README.md).
- 2026-12-17, phone test. Developer confirmed email delivery and successful code verification. Local Supabase showed one new confirmed account with age confirmation and v1 consent. Session restoration and logout were tested on the emulator.
- Web login verified with one owner, one staff account and denied non-staff accounts. The attendance preview uses manual refresh. Future gym operations must check onboarding server-side before granting access.
(Add anything that blocked you, decisions needed, or follow-ups here.)

- Flutter currently builds with `nfc_manager` 4.4.0 but warns that a future Flutter release will require the plugin to use built-in Kotlin. Check compatibility before upgrading Flutter.
- Hosted prototype restored. Applied 14 migrations and the three-plan catalog,
  deployed check-in, get-member-detail and staff-activate-membership, and
  verified the hosted Auth settings. Default hosted email uses links.
  First owner registration, verified role assignment and the mobile-data
  entrance test remain pending. See [cloud setup](docs/cloud.md).

- Staff dashboard password sign-in uses the same Supabase account as Android.
  Email links and codes remain available. Email quota errors offer password
  sign-in. Staff access still requires a gym assignment.

- [x] Separate customer and staff access. Android checks assignments before
  onboarding and home. The web dashboard directs customers to Android.
  See [database restrictions](docs/schema.md#customer-and-staff-accounts).

- [x] Owner-only staff roster, verified email invitations, Google sign-in
  on the hosted dashboard, cancellation, acceptance and audited revocation.
  [Staff workflow](web/README.md#staff-management)

## January reliability pass

- [x] Member recovery, staff password settings, offline desk sign-out and session isolation
- [x] Input bounds, checkout throttle, calendar index and reduced refresh traffic
- [x] Local 100-member load test, email recovery and database restore drill
- [ ] Verify hosted SMTP, Auth quotas, backups, Realtime and device flows before launch. See [operations](docs/operations.md).
