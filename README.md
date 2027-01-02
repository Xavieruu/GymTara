# GymTara

GymTara is a single-gym prototype for Silog Strength Club. Customers use
Android. Owners and staff use the [web dashboard](https://gymtara.vercel.app).
Both connect to Supabase. The hosted setup works with the desktop turned off.

## Start here

See [capacity tests, release checks and recovery](docs/operations.md) before rollout.

- [Build 15 · One-pass Android and dashboard test](docs/build-15.md)

- [Stabilization review](docs/stabilization.md), [API contracts](docs/api.md) and [release checks](docs/test-checklist.md)

- [Six-minute demo](docs/demo.md) and [local demo accounts](docs/schema.md#local-demo-data)
- [Cloud setup and signed Android build](docs/cloud.md)
- [Android development](mobile/README.md) and [web development](web/README.md)
- [Privacy and retention](docs/privacy-notice.md), [access review](docs/security-review.md)
  and [incident response](docs/incident-response.md)

## What to try

| Role | Workflow |
| --- | --- |
| Customer | Sign in, choose a plan, view receipts and check in with NFC or QR. Browse 1,324 offline exercises, save routines, log sets and view weekly training, streaks and personal records. Export personal data or request deletion from Profile. |
| Staff | Find a member, record cash, handle a manual check-in and follow live attendance. |
| Owner | Manage staff, membership plans and tags. Show a rotating QR, review deletion requests and compare sandbox receipts by month. |

Check-in needs internet. The server bills at most one visit per Manila day,
including returns through different entrance methods. Read the
[entrance guide](docs/nfc-check-in.md) for setup and limitations. The
[standalone NFC experiment](docs/nfc-spike.md) is separate from attendance.

Saved workouts stay encrypted on the phone until explicitly exported.
Local expiry reminders use the last synced monthly plan. Reopen the app
after renewal. Payment integrations use sandbox credentials only.

## Development

Use the Supabase CLI and a running container engine, Flutter with the Android
SDK, and Node with TypeScript stripping support. From the repository root,
start the local stack and run the checks below. Keep credentials out of Git.
Use disposable accounts for test payments and deletion.

```sh
supabase start
supabase test db
(cd web && npm ci && npm run lint && npm test && npm run build)
(cd mobile && flutter pub get && flutter analyze && flutter test --dart-define=GOOGLE_AUTH_ENABLED=true --dart-define=GYMTARA_AUTH_SCHEME=com.gymtara.gymtara.cloud)
```

See the [roadmap](plan.md), [checklist](tasks.md) and [schema](docs/schema.md)
for remaining launch decisions and access rules.
