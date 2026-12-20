# GymTara

A personal gym management project for one fictional gym, Silog Strength Club. Flutter members
and React staff share a Supabase backend. Workout data stays on the phone.

- [Android member app](mobile/README.md) — digital pass, NFC and QR check-in, attendance calendar, encrypted workout log and profile
- [Staff dashboard](web/README.md) — owner and staff sign-in, attendance, plans, member search and [cash payments](web/README.md#cash-payments)
- [Database and demo accounts](docs/schema.md#local-demo-data) — local migrations, seed and RLS tests
- [NFC entrance check-in](docs/nfc-check-in.md) — register a sticker, tap on Android and verify live attendance
- [NFC test app](docs/nfc-spike.md) — separate Android experiment with local receipts

Use local development data only. The NFC experiment does not authorize access
or record real attendance. See [the roadmap](plan.md) and [current tasks](tasks.md).

[Hosted prototype setup and phone test](docs/cloud.md)
