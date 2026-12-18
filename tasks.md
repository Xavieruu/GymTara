# tasks.md

Working checklist for GymTara. Pick **one task at a time**, finish it, check the box, then update this file.

**Current phase: 2 (Plans and payments)**

Phase 1 follow-up: live Google login is pending provider credentials.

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
- [ ] Edge Function: `create-payment` (PayMongo test mode, returns redirect URL)
- [ ] Mobile: payment flow with return deep link (`gymtara://payment-return`) and status polling
- [ ] Edge Function: `payment-webhook` (verify signature, idempotent via `provider_ref`, activate/extend membership)
- [x] Renewal logic: `max(now, valid_until) + 1 calendar month`, expiry at end of day Asia/Manila
- [x] Edge Function: `staff-activate-membership` (cash payment, audit logged)
- [x] Web: "Record cash payment" action, member search, status filters and receipts
- [x] Mobile: member code, payment history and automatic refresh after cash activation
- [x] Mobile: membership status on home (expiry, days left, visit balance and recent check-ins)
- [ ] Tests: webhook idempotency, failed/cancelled payments

## Phase 3: NFC check-in
- [ ] Web: register NFC tag (generate `tag_id` + `token`, store hash, show payload once) and deactivate tag
- [ ] Document tag writing and locking steps in `docs/`
- [ ] Postgres function `perform_check_in` (single transaction; all rules from `plan.md` 5.2 and 5.5)
- [ ] Edge Function `check-in` (thin wrapper around the RPC)
- [ ] Tests: expired, pending, invalid gym ID, invalid token, duplicate within 60 seconds, second tap same day
- [ ] Mobile: "Tap to check in" screen with NFC session handling
- [ ] Mobile: result screens for every case in `plan.md` section 11
- [ ] Mobile: QR fallback scanner
- [ ] Web: live attendance list via Realtime
- [ ] Web: manual check-in (staff, audit logged)
- [ ] Manual device test pass (see `docs/test-checklist.md`)

## Phase 4: Local workout tracking
- [ ] Local SQLite schema with encryption (`core/local_db/`)
- [ ] Workout logging UI (exercise, sets, reps, weight, notes)
- [ ] Workout history list
- [ ] CI/grep check: nothing under `features/workouts/` references Supabase or HTTP
- [ ] Tests for local workout logic

## Phase 5: Privacy and hardening
- [ ] Privacy notice text in `docs/privacy-notice.md` and shown in the app
- [x] `get-member-detail` function with audit logging; limited view for list screens
- [ ] Member data export and account deletion
- [ ] Retention policy documented (attendance, payments)
- [ ] Rate limiting on `check-in` and OTP
- [ ] Full RLS review; run the security checklist
- [ ] Incident-response checklist in `docs/`

## Phase 6: Polish and extras
- [ ] Per-visit passes (one billable visit per day, Asia/Manila)
- [ ] Progress charts, personal records, rest timer, streaks
- [ ] Admin reports (attendance, peak hours, sandbox revenue)
- [ ] Expiry reminders (push notifications)
- [ ] Optional: rotating QR at the front desk, app links with a domain
- [ ] Demo script and final README

---

## Notes and blockers

- 2026-12-17, Android 14 emulator. Verified local email signup, rejected incorrect code, accepted inbox code, restored incomplete and complete onboarding, rejected wrong password, signed back in, recovered after a disconnected profile fetch, and confirmed logout survived restart. [Device instructions](mobile/README.md).
- 2026-12-17, phone test. Developer confirmed email delivery and successful code verification. Local Supabase showed one new confirmed account with age confirmation and v1 consent. Session restoration and logout were tested on the emulator.
- Web login verified with one owner, one staff account and denied non-staff accounts. The attendance preview uses manual refresh. Future gym operations must check onboarding server-side before granting access.
(Add anything that blocked you, decisions needed, or follow-ups here.)

- Flutter currently builds with `nfc_manager` 4.4.0 but warns that a future Flutter release will require the plugin to use built-in Kotlin. Check compatibility before upgrading Flutter.