# GymTara member app

The default entry point runs email registration, verification, privacy consent
and member login against local Supabase. Use fictional accounts during development.

## Run on Android

1. From the project root run `supabase start` and `supabase migration up --local`.
   If the stack predates the confirmation template, use `supabase stop` followed
   by `supabase start` to reload configuration. Preserve the database backup.
2. Copy `mobile/env.example.json` to the ignored `mobile/env.json` if missing.
   Set SUPABASE_URL to `http://127.0.0.1:54321` and SUPABASE_ANON_KEY to the
   local anon key. Keep all server credentials out of this file.
3. Attach one USB debugging phone or launch one emulator. Run from the root.

```sh
adb reverse tcp:54321 tcp:54321
cd mobile
flutter pub get
flutter run --dart-define-from-file=env.json
```

4. Choose **Create account**. Use a new address such as `member01@gymtara.example`.
   Confirm adulthood, then choose **Send code**. Open [the local inbox](http://127.0.0.1:54324)
   on the computer. The six-digit code expires in ten minutes. After interruption,
   choose **I have a verification code** and re-enter the email and code.
5. Confirm both choices on the privacy screen. Close and reopen the app, then
   sign out and log in with the same email and password. Seeded accounts have
   no password. This flow does not assign a gym or activate a membership.

USB reconnections need a fresh port forward. Remove it when done with
`adb reverse --remove tcp:54321`. The [NFC experiment](../docs/nfc-spike.md)
has a separate launcher and shares the Android application ID.

## Optional Google login

Google login is disabled by default. Follow the [Supabase Google provider setup](https://supabase.com/docs/guides/auth/social-sign-in/auth-google)
using a development OAuth client. Register the local Supabase callback
`http://127.0.0.1:54321/auth/v1/callback` for that client. Keep
GOOGLE_CLIENT_ID and GOOGLE_CLIENT_SECRET in the local Supabase environment,
enable the Google provider under `[auth.external.google]` and restart the stack.
The Android return URI is `gymtara://auth-callback`. The debug build needs
`--dart-define=GOOGLE_AUTH_ENABLED=true` in addition to the env file.
Only use a dedicated test account. Google requires internet access.

## Checks

From mobile/ run `flutter analyze`, `flutter test` and
`flutter test --dart-define=GOOGLE_AUTH_ENABLED=true`. The Google tests
simulate a provider error. They do not prove a live Google login.
From the repository root run `supabase test db` after loading the local seed.
