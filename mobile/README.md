# GymTara member app

The default entry point runs email registration, verification, privacy consent
and membership enrollment against local Supabase. Use fictional accounts during development.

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
   Choose **Send code**. Open [the local inbox](http://127.0.0.1:54324)
   on the computer. The six-digit code expires in ten minutes. After interruption,
   choose **I have a verification code** and re-enter the email and code.
5. Choose a username after verification. Confirm your age once and accept the privacy notice. Close and reopen the app, then
   sign out and log in with the same email and password. Seeded accounts have
   no password.
6. Tap **Start membership** to enroll at Silog. Choose an active plan and tap
   **Save plan**. Home should show the plan and **Pending payment**. Restart
   the app to verify the choice persists. **Change plan** is available until a
   payment is in progress. Saving a plan never charges or grants access.
7. To test a stale offer, open the picker and change the price in the owner
   dashboard on another device. Saving the old offer should reload the list
   and ask you to review it. Pull down on home to refresh membership and
   recent attendance. NFC test receipts are separate from this history.

## Username

On Home, tap **Add username** or the current **@username** to edit it.
Use 3–24 letters (A–Z), digits or underscores. Capitalization is preserved,
and usernames differing only by case are treated as the same. Sign in with
your email as before. Staff can find your username once you enroll.

## Cash activation and renewal

Show the member code on Home to the person using the [staff dashboard](../web/README.md#cash-payments).
After they confirm a simulated payment, Home refreshes every 15 seconds while
visible and on app resume. Pull down to check immediately. Expand **Payment
history** to compare the amount, Manila time and receipt with the dashboard.
A new visit pack adds to any remaining visits. Monthly renewals add a calendar
month from the later of today or the existing expiry.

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
