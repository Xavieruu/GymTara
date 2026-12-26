# Stabilization checks · 23 December 2026

Use the [six-minute demo](demo.md) with disposable identities and a seeded
local database. Do not delete, charge or alter active customer accounts for QA.

## Automated and emulator checks

- [x] Database tests cover final debit, same-day return, revocation and next-day denial.
- [x] Database permissions cover the reporting and rotating QR schemas and private digest table.
- [x] Browser logic tests cover delayed responses, retries and cancellation. Render tests check distinct owner action labels and absence of staff tag controls.
- [x] Flutter tests cover large text, member isolation, day rollover, workout changes, renewal during sync and controller disposal.
- [x] Android emulator with a disposable enabled schedule. Force-stop removed both alarms and relaunch restored both on two consecutive cycles.

- [x] Chromium with sample tags and simulated visibility changes. Going offline removed Live QR, reconnecting while hidden kept it blank, and returning online in a visible tab fetched a fresh code.
- [x] Chromium keyboard checks for Live QR, Show QR, Add tag, Deactivate, Add member, member details and plan creation. Escape and close controls returned focus to the opener. Deactivate initially focused Cancel.

## Before release

- [ ] On a physical Android phone, sign in with Google and open a one-visit test pass.
- [ ] Scan Live QR first, then tap NFC within 60 seconds. Compare the entry and zero balance across Home, Profile and the owner list. Return after 60 seconds that day and check for one billed visit.
- [ ] Check next-day denial after Manila midnight. Verify revocation also prevents entry.
- [ ] On the hosted dashboard, hide the QR tab, return and disconnect the network. Verify stale codes disappear and a fresh QR appears on reconnect.
- [ ] Enable reminders, renew and sync. Check actual delivery, denied permission and sign-out on the target phone.
- [ ] With TalkBack and a desktop screen reader, distinguish similarly named tags and account requests. Test keyboard focus when opening, cancelling and closing dialogs.
- [ ] Verify hosted role revocation and exports with separate test accounts. Rehearse backup restoration and review the [security checklist](security-review.md).

## Exercise library and routines

- [x] Load the catalog without a network connection and check all source IDs and English instructions.
- [x] Search for an exercise, inspect steps and use the selection in a set.
- [x] Create and launch a routine. Confirm no sets are counted until logged.
- [x] Upgrade a disposable Android database. Check saved sessions, member isolation, editing, reordering and deletion.
- [ ] On a physical phone, restart the app and check a saved routine, log sets and inspect the optional JSON export.

## Build 8 workouts

- [x] Verify template coverage, favorites, recent movements, last-set hints, summaries and opt-in export in Flutter tests.
- [x] Restore a draft after restarting the widget tree and finish it once.
- [x] Verify encrypted schema migration, separate member favorites and drafts, and draft removal after saving on an Android emulator.
- [ ] On a phone, star a movement, save a template copy, log a set, close the app and resume under the same account. Confirm the clock includes time away.
- [ ] Finish once, check summary totals, reopen the exercise and check previous performance. Verify that discarding another draft leaves history unchanged.

## Build 9 workout timing

- [x] Select a routine exercise without opening the editor, logging a set or changing the start time.
- [x] Check invalid duration, custom countdown, logging during a break, early stop, expiry and resume.
- [ ] On a phone, switch movements during rest. Verify the elapsed clock continues, the countdown ends and the phone gives haptic feedback if enabled.

## Build 10 appearance and navigation

- [x] Flutter tests cover theme changes during workouts, text contrast on the main surface and Home shortcut visibility after finishing.
- [x] Review sample Android Home and workout screens in dark mode.
- [x] Check web login, owner and staff attendance layouts with sample data at 320, 390, 768 and 1366 pixels. Check keyboard skip navigation, period switching and directory filtering.
- [x] Verify Android package ID, build number and signing certificate against Build 9.
- [ ] On Android, check tab and set haptics, reduced motion and theme switching with a running countdown.
- [ ] On the hosted dashboard, check real owner and staff navigation and attendance updates after a check-in.

## Build 11 appearance and help

- [x] With a dark device preference, check that Android starts white, the setting persists in mock storage and switching themes preserves an active workout.
- [x] Open and dismiss workout help without adding sets. Review phone-sized light and dark previews.
- [x] In a browser with a dark system preference, confirm white startup, settings persistence after reload, Escape dismissal and focus return. Check sample owner, staff and login pages from 320 to 1366 pixels.
- [ ] On a phone, restart after changing dark mode. Check scrolling past the tab bar, help dismissal, large text and TalkBack.

## Build 12 workout shortcut

- [x] Check the GymTara header, start a workout, switch to Home and Progress, resume the same session and verify the shortcut disappears after finishing.
- [x] Verify the signed cloud APK has version code 12 and matches the Build 11 signing certificate.
- [x] In Chromium at 320 and 390 pixels, try both resume controls on the sample page at `/workout-preview.html` and check the set count and timer.
- [ ] Try the simulation in iPhone Safari. It only runs inside the page. Native Live Activities require a separate iOS build.

## Android reliability · Builds 13 and 14

- [x] Resume a draft with an expired rest silently. Start a new countdown and verify one haptic request at expiry.
- [x] Simulate transient and persistent storage failures. Check that the app retries once, allows manual recovery and never restores a finished draft.
- [x] Simulate a membership fetch failure after authentication. Log a set, leave the tab, resume, finish and restore membership access without losing local history.
- [x] Simulate denied notification access, open settings and verify that opting in still requires the member to turn on reminders.
- [ ] On an Android phone, verify notification settings navigation, denial, opt-in and delivery for an active monthly plan. Check that a visit pass has no scheduled expiry alerts.
