# Stabilization checks · 23 December 2026

Use the [six-minute demo](demo.md) with disposable identities and a seeded
local database. Do not delete, charge or alter active customer accounts for QA.

## Automated and emulator checks

- [x] Database tests cover final debit, same-day return, revocation and next-day denial.
- [x] Database permissions cover the reporting and rotating QR schemas and private digest table.
- [x] Browser logic tests cover delayed responses, retries and cancellation. Render tests check distinct owner action labels and absence of staff tag controls.
- [x] Flutter tests cover large text, member isolation, day rollover, workout changes, renewal during sync and controller disposal.
- [x] Android emulator with a disposable enabled schedule. Force-stop removed both alarms and relaunch restored both on two consecutive cycles.

## Before release

- [ ] On a physical Android phone, sign in with Google and open a one-visit test pass.
- [ ] Scan Live QR first, then tap NFC within 60 seconds. Compare the entry and zero balance across Home, Profile and the owner list. Return after 60 seconds that day and check for one billed visit.
- [ ] Check next-day denial after Manila midnight. Verify revocation also prevents entry.
- [ ] Hide the QR tab, return and disconnect the network. Verify stale codes disappear and a fresh QR appears on reconnect.
- [ ] Enable reminders, renew and sync. Check actual delivery, denied permission and sign-out on the target phone.
- [ ] With TalkBack and a desktop screen reader, distinguish similarly named tags and account requests. Test keyboard focus when opening, cancelling and closing dialogs.
- [ ] Verify hosted role revocation and exports with separate test accounts. Rehearse backup restoration and review the [security checklist](security-review.md).

## Exercise library and routines

- [x] Load the catalog without a network connection and check all source IDs and English instructions.
- [x] Search for an exercise, inspect steps and use the selection in a set.
- [x] Create and launch a routine. Confirm no sets are counted until logged.
- [x] Upgrade a disposable Android database. Check saved sessions, member isolation, editing, reordering and deletion.
- [ ] On a physical phone, restart the app and check a saved routine, log sets and inspect the optional JSON export.
