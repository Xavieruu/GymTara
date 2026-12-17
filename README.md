# GymTara

A personal gym management project using fictional local gyms. Flutter members
and React staff share a Supabase backend. Workout data stays on the phone.

- [Android member app](mobile/README.md) — email registration, OTP verification, consent and login
- [Staff dashboard](web/README.md) — owner and staff sign-in, assigned gym access and recent attendance
- [Database and demo accounts](docs/schema.md#local-demo-data) — local migrations, seed and RLS tests
- [NFC test app](docs/nfc-spike.md) — separate Android experiment with local receipts

Use local development data only. The NFC experiment does not authorize access
or record real attendance. See [the roadmap](plan.md) and [current tasks](tasks.md).
