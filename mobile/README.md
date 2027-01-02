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

## Password recovery

Select **Forgot password?** and enter the account email. Open the local inbox
or your hosted email, then enter the six-digit reset code within ten minutes.
Use a new password of at least eight characters and sign in again. If the
code expires or the password is rejected, request a fresh code. A reset
does not open the dashboard or persist a recovery session on the phone.
The Supabase **Reset password** template must include `{{ .Token }}`.
Existing accounts can still sign in with their previous shorter password.

## Appearance and feedback

GymTara opens in white by default. Use **Profile → Settings → Dark mode**
to change the appearance on this phone. The choice persists across sign-ins.
Switching themes keeps the current workout open. Tap the information button
next to a heading for help, then swipe down or tap Close to dismiss it.
Home shows the number of different days visited this week in Manila. If a workout is
in progress or a draft is available, **Continue workout** stays above the tabs on
Home, Progress and Profile. Tap it to open the log or recovery options.
Tab changes and new sets request a light haptic response. The selected tab changes
without animation when the system requests reduced motion.

## Member navigation

- **Home** shows the digital pass, this week's visits with today highlighted and recent check-ins.
- In **Workouts**, start a session or open a routine. Choose an exercise and do the set.
  Tap **Log completed set**, enter actual reps, optional weight in kg and notes, then **Log set**.
  The elapsed clock runs continuously through exercise changes and breaks.
  Tap the duration beside **Start rest** to select a preset or enter 1 to 3,600 seconds.
  **Set duration** changes the interval. Only **Start rest** runs the countdown.
  You can log a set during a break or tap **Stop rest** to end it early.
  Tap a set to edit it or open its menu to remove it. Switching tabs keeps the timer running.
  **Finish workout → Finish** saves sessions with at least one set. Expand an entry under
  **Workout history** to see the sets. The summary shows duration, sets, reps, movements and total weight
  lifted (reps × external kg, with bodyweight contributing zero).
  Finished sessions stay encrypted on this phone for the same account. Uninstalling the app
  or clearing its data removes the history. There is no cloud backup.
- **Check in** opens the NFC reader from any tab. Choose **Scan QR code** to use the camera instead. Both methods return you to the same tab.
- **Progress** groups attendance by Manila date. Choose a month, then select a date
  to filter visits. Repeat check-ins count separately but add only one visited day.
- **Profile** shows your identity, editable username, membership status, plan, balance or expiry,
  member code, payment history and sign-out. Pull to refresh after a name change at the desk.
  The initial on Home is a shortcut to Profile. Android Back returns to Home from another tab.

## Username

On Profile, tap **Add username** or the current **@username** to edit it.
Use 3–24 letters (A–Z), digits or underscores. Capitalization is preserved,
and usernames differing only by case are treated as the same. Sign in with
your email as before. Staff can find your username once you enroll.

## NFC attendance

Use **Tap to check in** from Home with an active membership. See the [physical sticker test](../docs/nfc-check-in.md).

## Cash activation and renewal

Show the member code on Home to the person using the [staff dashboard](../web/README.md#cash-payments).
While visible, Home checks every 15 seconds for pending payments and renewals
on expired or used-up passes. Other enrolled accounts and failed requests refresh
once per minute. Resume the app or pull down to refresh immediately. Pull down to check immediately. Open **Profile** and expand **Payment history** to compare the amount, Manila time and receipt with the dashboard.
A new visit pack adds to any remaining visits. Monthly renewals add a calendar
month from the later of today or the existing expiry.

USB reconnections need a fresh port forward. Remove it when done with
`adb reverse --remove tcp:54321`. The [NFC experiment](../docs/nfc-spike.md)
has a separate launcher and shares the Android application ID.

## Optional Google login

For the signed Android app see [hosted Google sign-in](../docs/cloud.md#google-sign-in-for-android-members).

Google login is disabled by default for local development. Follow the [Supabase Google provider setup](https://supabase.com/docs/guides/auth/social-sign-in/auth-google)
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

## Workout storage test

On a disposable Android emulator, run `flutter run -d <emulator-id> -t tool/check_workouts.dart`.
The test writes two synthetic sets, closes and reopens the database, checks a second
account and inspects the encrypted file for a readable SQLite header or plaintext notes.
Look for `Workout smoke test passed`. Rebuild the normal app before using GymTara.

### Workout progress

Open **Progress → Workout progress** to see eight Monday-based weeks of
distinct Manila training days and consecutive days through today or yesterday.
Personal records use the heaviest set, then most reps for a tie. Bodyweight
sets compete on reps. Exercise names ignore case and extra whitespace.
These figures use only saved workouts for the current account on this device.

### Android expiry reminders

Open **Profile → Expiry reminders** and allow notifications. If Android blocks
the request, tap **Notification settings**. Allow notifications for GymTara,
then return and switch on expiry reminders if they are still off. For active
monthly plans, the phone schedules inexact reminders around 09:00 Manila
time three days before expiry and on the final day. Android may delay them.
Past reminders are skipped. Changes take effect on the next membership
sync. A renewal made while the app stays closed can leave an outdated
reminder until you reopen it. These are local notifications. They require
no Firebase project, server delivery, or remote device token.

The phone stores the opted-in member ID and schedule in private app
preferences. Signing out or turning off reminders removes them. The
current schedule is restored after reboot or reopening a force-stopped app. Visit passes have no end date.

### Exercise data

The Android bundle includes an English text subset of
[hasaneyldrm/exercises-dataset](https://github.com/hasaneyldrm/exercises-dataset/tree/7455efae41b330c265e7cd4b78dfa848e7ce5ebd)
by Hasan Emir Yıldırım. See [the bundled license](assets/exercises/LICENSE.txt).
The 1,324 entries include IDs, target and secondary muscles, body areas,
equipment and ordered instructions. Duplicate names include their source
IDs so the workout history can distinguish them. No Gym visual thumbnails
or GIFs are bundled or requested. Rebuild with
`python3 tool/import_exercises.py` from the mobile directory.

Choose **Workouts → Exercise library** to search by name, body area,
muscle or equipment. Choosing equipment limits the target menu to compatible
primary muscles. Choosing a muscle limits the equipment menu in the same way.
Select **All** in one menu to widen the other.

Open a result for instructions. For 33 exercises, tap either position to zoom.
These offline illustrations are by Everkinetic, via wger, under
[CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).
Tap the credit for sources or see the [image credits](assets/exercises/poses/CREDITS.txt).
Other entries show an original movement sketch or a target-area diagram.
The latter highlights the primary region and does not demonstrate technique.
During a session, use **Choose exercise** or **Change exercise**.
To log a custom movement, type its name in **Log completed set**.

### Saved routines

Go to **Workouts → New routine**. Name the routine, add catalog entries
or custom exercises, then use the arrows to change their order. Save and
tap the routine to start. Tap a movement to select it and use **Log completed set**
after each set. Starting a routine never adds sets automatically.
The pencil edits a saved routine, including deletion. Saved sessions remain
in history when you edit or delete a routine.

Choose **Routine templates** for a customizable Push, Pull, Legs, Upper body
or Lower body routine. Each of the 11 movements in these templates has an
illustration or two-position sketch in the library alongside its written steps.
The sketches show the motion only. Refer to the steps for grip and setup.

Star a catalog entry to pin it under **Favorites**. **Recent** matches
library entries against the last 20 distinct exercise names in saved workouts.
In the set editor, the previous workout hint uses the last saved set for that
name, ignoring case. Enter the reps and weight you actually completed.

### Resume a workout

GymTara saves the start time, current exercise, routine, rest settings and logged sets to
an encrypted draft after changes. Unsubmitted text stays in the editor.
Reopen **Workouts** with the same account to resume or discard a draft.
Elapsed time includes time away. A rest that ended while the app was closed
stays silent on resume. If a draft write fails, GymTara retries once after
three seconds. If the warning remains, tap **Retry** before closing the app.
The latest edits are in memory until the save succeeds.

After sign-in, local logging can continue while membership data is unavailable.
Gym entry still requires an online check. Finishing with sets saves the session
and clears its draft together. An empty session leaves no history.

Build 8 upgrades the encrypted database to version 4. Version 3 adds
favorites and version 4 adds the draft. Older builds cannot open that
upgraded database. For a rollback, keep the current database helper and
ship a compatible higher-numbered build. Avoid uninstalling or clearing data.
**Profile → Privacy & data → Include workouts from this device** adds
history, routines, favorite IDs and any draft to the exported JSON.
Protect the file as private data. It is unencrypted and there is no import flow.

To exercise migration, isolation and CRUD on an emulator, run
`flutter run -t tool/check_routines.dart`. This uses disposable non-UUID
accounts and opens the local exercise catalog when the checks finish.
