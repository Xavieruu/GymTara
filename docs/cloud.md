# GymTara hosted prototype

The [staff dashboard](https://gymtara.vercel.app) and Android cloud build use
[GymTara on Supabase](https://supabase.com/dashboard/project/dufivcyjczrxoiysudcr).
Keep test accounts separate from real gym data. The local stack and its
entrance tags, sessions and membership records are independent.

## Backend setup

Check the linked project and review pending migrations before applying them.
Run from the repository root with the project active.

```sh
supabase projects list
supabase db push --remote --dry-run
supabase db push --remote
supabase db query --remote --file supabase/hosted/catalog.sql
supabase functions deploy check-in get-member-detail staff-activate-membership --remote --use-api
```

The catalog adds the gym and three plans. Keep supabase/seed.sql local.
Enable email confirmation, set six-digit codes with a 600-second lifetime
and set the site URL to https://gymtara.vercel.app. The default email
provider sends links. Members open the confirmation link and return to
Android to sign in with their password. Staff can use their Android email and password on the dashboard.
For passwordless access, open the sign-in link in the desired browser. Local email uses codes.
For hosted codes, configure custom SMTP and apply confirmation.html and
staff-login.html from supabase/templates to confirmation and magic link
emails respectively. Verify delivery before inviting outside testers.

The first owner must have a verified account. Check the intended user's
UUID and email before assigning the owner role in gym_staff. Staff login
does not create accounts. Register a hosted entrance tag and generate its
QR from the dashboard. Keep the local sticker intact for development.

## Rebuild on this workstation

The private directory ~/.config/gymtara holds cloud.json and web.env with
the project URL and publishable key. Back up cloud.p12 and password securely
for future APK updates. Never upload that directory.

```sh
(cd mobile && ORG_GRADLE_PROJECT_gymtaraCloud=true flutter build apk --release \
  --dart-define-from-file="$HOME/.config/gymtara/cloud.json")
(cd web && set -a && . "$HOME/.config/gymtara/web.env" && npm run build -- --outDir ../build/cloud-dashboard)
cp web/vercel.json build/cloud-dashboard/
(cd build/cloud-dashboard && npx vercel@69.6.0 deploy --prod)
```

Verify the Vercel project is gymtara before publishing. The cloud package
com.gymtara.gymtara.cloud has separate storage. Existing workout logs stay
in the original app. Keep that installation if you need its logs.

## Phone test

Disconnect USB, switch off Wi-Fi and use mobile data. Register and confirm a
test member, record cash on the hosted dashboard, then test NFC and QR using
the [entrance checklist](nfc-check-in.md) without the local setup steps.
Confirm one visit debit and live staff attendance. Restart the app and check
that a saved workout remains visible to the same user.
