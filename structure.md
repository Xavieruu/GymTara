# GymTara: File and Code Structure Guide

How to organize the repository so the project stays readable as it grows. This guide goes with `plan.md`; the folder layout here matches section 13 of the plan.

**Core principles**
1. **Organize by feature, not by file type.** Everything about check-in lives together, instead of scattering screens, models, and API calls across the app.
2. **One direction of dependencies.** UI depends on state, state depends on data, data depends on the backend. Never the reverse.
3. **The server decides.** Business rules (who may enter, what a visit is, payment status) live in Postgres functions and Edge Functions, never only in the apps.
4. **Privacy boundary in code.** Workout code never touches the network (see section 4.3).
5. **Small, named, predictable files.** If you can't guess where something lives, the structure is wrong.

---

## 1. Repository Layout (monorepo)

```
gymtara/
├── README.md                 # What this is, how to run each part
├── plan.md                   # Product and technical plan
├── structure.md              # This file
├── .gitignore
├── docs/
│   ├── privacy-notice.md     # Draft privacy notice (RA 10173)
│   ├── threat-model.md       # NFC and security notes (from plan section 9)
│   ├── api.md                # Edge Function request/response shapes
│   └── test-checklist.md     # Manual device test checklist
├── supabase/                 # Backend (database + server logic)
├── web/                      # React admin dashboard
└── mobile/                   # Flutter member app
```

One repo keeps the schema, the functions, and both clients in sync. Each top-level folder has its own tooling and can be run independently.

---

## 2. Backend: `supabase/`

```
supabase/
├── config.toml
├── seed.sql                          # Demo gym, owner, plans (dev only)
├── migrations/
│   ├── 20261105000100_create_core_tables.sql
│   ├── 20261105000200_create_membership_tables.sql
│   ├── 20261105000300_create_checkin_tables.sql
│   ├── 20261105000400_rls_policies.sql
│   ├── 20261105000500_rpc_check_in.sql
│   └── ...
├── functions/
│   ├── _shared/                      # Code reused by every function
│   │   ├── cors.ts
│   │   ├── supabase-client.ts        # User client and service-role client
│   │   ├── auth.ts                   # getUser(), requireStaff(gymId)
│   │   ├── errors.ts                 # Typed error responses
│   │   └── types.ts
│   ├── check-in/
│   │   ├── index.ts                  # Entry point (thin: parse, call RPC, respond)
│   │   └── index.test.ts
│   ├── create-payment/
│   ├── payment-webhook/
│   ├── staff-activate-membership/
│   └── get-member-detail/
└── tests/
    ├── rls_members.test.sql
    ├── rls_staff.test.sql
    └── rpc_check_in.test.sql
```

**Rules**
- **Migrations are append-only.** Never edit a migration that was already applied; add a new one. Name format: `YYYYMMDDHHMMSS_short_description.sql`. One concern per file.
- **Group SQL by purpose:** tables first, then RLS, then functions (RPCs). Policies for a table go in the RLS migration, not mixed into table creation, so they are easy to review together.
- **Edge Functions are thin.** `index.ts` validates input, calls a Postgres RPC or the payment provider, and returns a response. Rules that must be atomic (check-in plus visit decrement) live in a Postgres function so they run in one transaction.
- **Shared code goes in `_shared/`.** Don't copy CORS, auth, or error helpers between functions.
- **Each function has its own folder and a test file.** Folder names are `kebab-case` and match the URL.
- **Secrets** (PayMongo keys, webhook secret, service role key) are set with `supabase secrets set` and read from `Deno.env`. Never hardcode.
- **Seed data is for dev only** and never contains real people.

---

## 3. Web Dashboard: `web/`

```
web/
├── package.json
├── vite.config.ts
├── tailwind.config.ts
├── tsconfig.json
├── .env.example
├── index.html
└── src/
    ├── main.tsx
    ├── app/
    │   ├── App.tsx
    │   ├── router.tsx             # Route table + route guards
    │   └── providers.tsx          # QueryClient, Auth, etc.
    ├── lib/
    │   ├── supabase.ts            # Single Supabase client instance
    │   ├── format.ts              # Money (centavos to pesos), dates (PHT)
    │   └── constants.ts
    ├── components/
    │   ├── ui/                    # Generic: Button, Input, Modal, Table, Badge
    │   └── layout/                # Sidebar, Topbar, PageShell
    ├── hooks/                     # Cross-feature hooks (useDebounce, useRole)
    ├── types/
    │   └── database.ts            # Generated Supabase types
    └── features/
        ├── auth/
        │   ├── pages/LoginPage.tsx
        │   ├── components/
        │   ├── hooks/useSession.ts
        │   └── api.ts
        ├── attendance/
        │   ├── pages/AttendancePage.tsx      # Live list via Realtime
        │   ├── components/CheckInRow.tsx
        │   ├── hooks/useLiveCheckIns.ts
        │   └── api.ts
        ├── members/
        │   ├── pages/MembersPage.tsx
        │   ├── pages/MemberDetailPage.tsx    # Uses get-member-detail (audited)
        │   ├── components/
        │   └── api.ts
        ├── plans/
        ├── payments/                          # Record cash payment, payment list
        ├── tags/                              # Register and deactivate NFC tags
        └── reports/                           # Phase 2
```

**Rules**
- **Features own their pages, components, hooks, and API calls.** Move something to `components/` or `hooks/` only when a second feature needs it.
- **API calls live in each feature's `api.ts`.** Components never call `supabase` directly; they use hooks (TanStack Query) that call `api.ts`.
- **One Supabase client** in `lib/supabase.ts`. Only the anon key is used here.
- **Generate types** from the database (`supabase gen types typescript`) into `types/database.ts`; don't hand-write table types.
- **Route guards** in `router.tsx` check the staff/owner role (from `gym_staff`). The UI check is only for convenience; RLS is the real protection.
- **Naming:** components and pages `PascalCase.tsx`; hooks `useThing.ts`; everything else `camelCase.ts`.
- **No personal workout or tracking data** appears anywhere in the web app.
- **Tailwind v4:** enabled through the `@tailwindcss/vite` plugin in `vite.config.ts` and `@import "tailwindcss";` in `src/index.css`. There is no `tailwind.config.ts`.

---

## 4. Mobile App: `mobile/`

```
mobile/
├── pubspec.yaml
├── env.example.json              # Copy to env.json; run with --dart-define-from-file=env.json
├── android/  ios/
├── test/                         # Mirrors lib/ structure
└── lib/
    ├── main.dart                 # Init Supabase, run app
    ├── app/
    │   ├── app.dart              # MaterialApp.router
    │   ├── router.dart           # go_router + auth redirect
    │   └── theme/
    │       ├── app_theme.dart
    │       ├── colors.dart
    │       └── typography.dart
    ├── core/
    │   ├── config/env.dart       # Reads Supabase URL and anon key
    │   ├── supabase/supabase_client.dart
    │   ├── nfc/
    │   │   ├── nfc_service.dart          # Start/stop sessions, read NDEF
    │   │   └── tag_payload.dart          # Parse "gymtara:v1:..." payload
    │   ├── storage/secure_storage.dart
    │   ├── local_db/
    │   │   ├── app_database.dart         # Drift/SQLite setup (encrypted)
    │   │   └── tables/
    │   ├── errors/app_exception.dart
    │   ├── utils/                        # Date (PHT), money formatting
    │   └── widgets/                      # Shared buttons, loaders, error views
    └── features/
        ├── auth/
        │   ├── data/auth_repository.dart
        │   ├── providers/auth_providers.dart
        │   └── presentation/
        │       ├── screens/ (login_screen.dart, otp_screen.dart, consent_screen.dart)
        │       └── widgets/
        ├── onboarding/            # Join gym by code/QR
        ├── membership/
        │   ├── data/membership_repository.dart
        │   ├── domain/membership.dart        # Model + expiry helpers
        │   ├── providers/
        │   └── presentation/
        ├── payments/              # Create payment, deep-link return, status polling
        ├── checkin/
        │   ├── data/check_in_repository.dart # Calls the check-in function
        │   ├── domain/check_in_result.dart   # Success / denied(reason) states
        │   ├── providers/check_in_controller.dart
        │   └── presentation/
        │       ├── screens/ (tap_screen.dart, result_screen.dart, qr_scan_screen.dart)
        │       └── widgets/
        ├── workouts/              # LOCAL ONLY (see 4.3)
        │   ├── data/
        │   │   ├── workout_dao.dart          # Reads/writes SQLite only
        │   │   └── workout_repository.dart
        │   ├── domain/ (workout_session.dart, exercise.dart, set_entry.dart)
        │   ├── providers/
        │   └── presentation/
        └── settings/              # Privacy, export/delete my data, logout
```

### 4.1 Layers inside each feature

| Layer | Folder | Responsibility | May depend on |
|-------|--------|----------------|---------------|
| Presentation | `presentation/` | Screens and widgets. Display state, send user actions | providers, domain |
| State | `providers/` | Riverpod providers/controllers. Hold UI state, call repositories | data, domain |
| Domain | `domain/` | Plain Dart models and small pure logic (e.g. days left) | nothing |
| Data | `data/` | Repositories that talk to Supabase, functions, or SQLite | core, domain |

**Allowed direction:** `presentation → providers → data → core`. `domain` is shared by all and depends on nothing.

**Don't:** call Supabase from a widget, put business rules in widgets, or import one feature's `data/` folder into another feature. If two features need the same thing, expose it through a provider or move it to `core/`.

### 4.2 Conventions
- **Files:** `snake_case.dart`. **Classes:** `PascalCase`. One main class per file.
- **Suffixes:** `_screen.dart`, `_repository.dart`, `_providers.dart`, `_controller.dart`, `_service.dart`.
- **State:** Riverpod throughout. Check-in results and errors are modeled as explicit states (`loading`, `success`, `denied(reason)`, `error`) so every edge case in plan section 11 has a UI.
- **Config:** the Supabase URL and anon key come from `core/config/env.dart` (via `--dart-define` or a git-ignored env file). Never the service role key.
- **Tests** mirror `lib/`: `test/features/checkin/...`.

### 4.3 Privacy boundary (workouts must stay local)
- `features/workouts/` **must never import** `supabase_flutter`, `core/supabase/`, or any HTTP client. Only `core/local_db/` is allowed.
- Add a lint or a simple CI check (a `grep` for `supabase` inside `features/workouts/`) that fails if this rule is broken.
- Exports are user-initiated, written to a file, and encrypted. They never go through the gym's backend.

---

## 5. Naming Conventions Summary

| Thing | Convention | Example |
|-------|------------|---------|
| SQL tables and columns | `snake_case`, plural tables | `check_ins`, `valid_until` |
| SQL migrations | `YYYYMMDDHHMMSS_description.sql` | `20261105000500_rpc_check_in.sql` |
| RPC / SQL functions | `snake_case`, verb first | `perform_check_in` |
| Edge Function folders | `kebab-case` | `staff-activate-membership` |
| TypeScript variables/functions | `camelCase` | `getMemberDetail` |
| React components | `PascalCase.tsx` | `CheckInRow.tsx` |
| Dart files | `snake_case.dart` | `check_in_repository.dart` |
| Dart classes | `PascalCase` | `CheckInRepository` |
| Git branches | `type/short-description` | `feat/nfc-check-in` |
| Env variable names | `UPPER_SNAKE_CASE` | `SUPABASE_URL` |

---

## 6. Environment Files and Secrets

```
web/.env.example
    VITE_SUPABASE_URL=
    VITE_SUPABASE_ANON_KEY=

mobile/env.example.json (copy to env.json, which is git-ignored)
    SUPABASE_URL, SUPABASE_ANON_KEY

supabase/.env.example (for local function development)
    PAYMONGO_SECRET_KEY=
    PAYMONGO_WEBHOOK_SECRET=
```

**Rules**
- Commit only the `.env.example` files with empty values. Real `.env` files are in `.gitignore`.
- The **service role key** exists only as a Supabase secret used by Edge Functions. It must never appear in `web/` or `mobile/`.
- Keep separate keys for local dev, demo/prod, and test-mode payment.

**Minimum `.gitignore` entries**
```
.env
.env.*
!.env.example
node_modules/
dist/
build/
.dart_tool/
.flutter-plugins*
*.keystore
*.jks
supabase/.branches
supabase/.temp
```

---

## 7. Git and Workflow Conventions

- **Branches:** `main` is always working. Work on `feat/...`, `fix/...`, `chore/...`, `docs/...` branches and merge when done and tested.
- **Commits:** short, imperative, with a type prefix: `feat: add NFC tag parser`, `fix: handle expired membership message`, `docs: update plan`.
- **Order of work for a new feature:**
  1. Database: migration (table, RLS, RPC) and a test.
  2. Backend: Edge Function (if needed) and its test.
  3. Clients: repository, provider, then UI.
  4. Update `docs/api.md` and `plan.md` if behavior changed.
- **Regenerate types** (`supabase gen types`) after every schema change.

---

## 8. Checklist: Adding a New Feature

1. Does it need new data? Add a migration, RLS policies, and tests in `supabase/`.
2. Does it need server-side logic or secrets? Add an Edge Function with shared helpers from `_shared/`.
3. Create `features/<name>/` in each client that needs it, with the layer folders above.
4. Keep API calls in `api.ts` (web) or `data/` (mobile), never in UI files.
5. Handle loading, empty, error, and denied states.
6. Confirm no personal tracking data crosses the privacy boundary.
7. Update `docs/` and add the manual test steps to `docs/test-checklist.md`.

---

## 9. Where Does This Go? (quick reference)

| I need to... | Put it in |
|--------------|-----------|
| Change a table or policy | New file in `supabase/migrations/` |
| Add a rule that must be atomic (check-in, visit count) | Postgres function in `supabase/migrations/` |
| Call PayMongo or use a secret | An Edge Function in `supabase/functions/` |
| Reuse auth/CORS code across functions | `supabase/functions/_shared/` |
| Add a dashboard page | `web/src/features/<feature>/pages/` |
| Add a reusable button or table | `web/src/components/ui/` |
| Read the NFC tag | `mobile/lib/core/nfc/` |
| Add a mobile screen | `mobile/lib/features/<feature>/presentation/screens/` |
| Save a workout | `mobile/lib/features/workouts/data/` (local SQLite only) |
| Format pesos or dates | `lib/format.ts` (web) or `core/utils/` (mobile) |
| Document an endpoint | `docs/api.md` |