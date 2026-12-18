# CLAUDE.md

Guidance for AI coding agents working in this repository. Read this first, every session.

## Project

**GymTara**: a solo student project. Gym members tap their phone on an NFC tag at the gym entrance to check in. The gym records attendance and membership only. Members track workouts **locally on their phone**; the gym never sees workout data.

- **Mobile (members):** Flutter
- **Web (gym owner/staff dashboard):** React + Vite + Tailwind CSS
- **Backend:** Supabase (Postgres, Auth, RLS, Edge Functions, Realtime)
- **Payments:** PayMongo **test mode** only (GCash/Maya), plus staff-recorded cash payments

## Read these before big changes

| File | What it answers |
|------|-----------------|
| `plan.md` | What we are building and why; flows, security, roadmap |
| `structure.md` | Where every kind of file goes; naming; layer rules |
| `docs/schema.md` | Database tables, relationships, RLS rules |
| `tasks.md` | Current phase, what is done, what is next |

If the code and the docs disagree, **stop and ask**, or update the docs in the same change. Do not silently diverge.

## Repository map

```
supabase/   migrations, Edge Functions, SQL tests
web/        React admin dashboard
mobile/     Flutter member app
docs/       schema, api, threat model, test checklist
```

## Commands

```bash
# Backend (from repo root)
supabase start                         # local Postgres, Auth, Studio
supabase db reset                      # re-run migrations + seed.sql
supabase test db                       # run SQL/RLS tests
supabase functions serve               # run Edge Functions locally
supabase gen types typescript --local > web/src/types/database.ts

# Web
cd web && npm install
npm run dev                            # dev server
npm run lint && npm run build          # must pass before finishing a task

# Mobile
cd mobile && flutter pub get
flutter run                            # run on connected Android device
flutter analyze && flutter test        # must pass before finishing a task
```

## Hard rules (never break these)

1. **Workout data stays on the phone.** Nothing in `mobile/lib/features/workouts/` may import `supabase_flutter`, `core/supabase/`, or any HTTP client. Local SQLite only.
2. **The server decides access.** Check-in validity, visit counting, and payment status are decided in Postgres functions or Edge Functions, never trusted from the client.
3. **No secrets in the repo or the clients.** The Supabase **service role key**, PayMongo keys, and webhook secrets live only as Supabase secrets used by Edge Functions. Clients use the anon key only. Commit only `.env.example` files.
4. **Migrations are append-only.** Never edit a migration that has been applied; add a new one named `YYYYMMDDHHMMSS_description.sql`.
5. **RLS on every table.** A new table is not done until it has RLS enabled, policies, and a test.
6. **Roles come only from `gym_staff`.** Never store a role on `profiles`. Clients can never write to `gym_staff`, `check_ins`, `payments`, or `audit_log`.
7. **Never mark a payment successful from the app.** Only the verified webhook (or a staff cash action) does.
8. **Staff access to member details goes through the audited function** (`get-member-detail`), which writes an `audit_log` row.
9. **Money is integer centavos.** Timestamps are `timestamptz`. Expiry and "visit day" are computed in `Asia/Manila`.
10. **Use only sandbox/test payment keys.**

## Conventions

- **Organize by feature**, not by file type (see `structure.md`).
- **Mobile layers:** `presentation → providers → data → core`; `domain` depends on nothing. No Supabase calls from widgets.
- **Web:** API calls live in each feature's `api.ts`; components use hooks, never `supabase` directly.
- **Naming:** SQL `snake_case`; Edge Function folders `kebab-case`; React components `PascalCase.tsx`; Dart files `snake_case.dart`.
- **Check-in results** are explicit states: `loading`, `success`, `denied(reason)`, `error`. Every case in `plan.md` section 11 needs a clear user-facing message.
- **Edge Functions are thin:** validate input, call an RPC or provider, return a typed response. Atomic rules go in Postgres functions.
- Prefer small, complete changes over large rewrites. Keep files focused.

## Mobile and web UI/UX

- Use `ui-ux-pro-max` and `frontend-design` when designing or revising GymTara screens. Consult the Flutter guidance for the member app and React guidance for the staff dashboard.
- Keep branding, terminology and status meanings consistent. Prioritize one-handed actions and clear tap feedback on Android, and keyboard navigation and scannable information on the web.
- Check contrast, focus, touch targets, text scaling and relevant loading, empty, error and success states. Review the rendered screens at phone and desktop sizes as appropriate.

## Workflow

1. Open `tasks.md`; work on **one task at a time** from the current phase.
2. For a new feature, go in this order: migration + RLS + test, then Edge Function + test, then client repository, provider, and UI.
3. Regenerate types after schema changes.
4. Before finishing: run lint, analyze, build, and tests for the parts you touched.
5. Update `tasks.md` (check the box) and any doc whose behavior changed.
6. Summarize what changed and anything left unfinished.

## When unsure

Ask instead of guessing, especially about: security and privacy behavior, payment handling, RLS policies, and anything that changes the schema or a documented rule. Do not add dependencies, new services, or new product features that are not in `plan.md` without asking.

## Assumptions currently in force

- Android is the primary test device (iPhone later).
- One gym only, Silog Strength Club. No gym selector, join codes or self-service gym creation. Keep the gym UUID for existing NFC payloads.
- Members are 18+ (age confirmation at signup).
- No custom domain: the member opens the app and presses "Tap to check in" (a tap does not launch the app).
- Check-in is **online-only**; there is no offline queue in the MVP.
