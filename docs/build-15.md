# GymTara Build 15 · One-pass test

Use the customer account on Android and the owner account in a separate browser. You can run the main checks with one monthly customer. No online checkout is needed.

## Main pass · about ten minutes

- [ ] **Workout recovery.** Start a workout, select an exercise and log a set. Set a short rest and start it. Go Home and check the pinned **Continue workout** timer. Close GymTara from recent apps. After the rest ends, reopen GymTara, tap **Continue workout → Resume workout** and check the set and elapsed time. An expired rest should stay silent.
- [ ] **While training.** Switch to dark mode under **Profile → Settings**, return to the workout and change the exercise. The session clock should continue. Finish once and check Progress. Use a real workout or a disposable account because finished sets enter local history.
- [ ] **Entrance.** Open [NFC tags](https://gymtara.vercel.app/tags) and choose **Live QR** for an active tag. On Android choose **Check in → Scan QR code**. Tap the NFC tag within 60 seconds. Expect **Already checked in** on the second attempt. The first successful scan records attendance and can consume a visit. Skip this step unless you intend to record the entry.
- [ ] **Attendance.** Open [Attendance](https://gymtara.vercel.app/dashboard). Check the latest entry and the busiest hour under Daily. Switch to Weekly and compare the busiest day. Attendance uses Manila time.
- [ ] **Revenue.** Open [Revenue](https://gymtara.vercel.app/revenue) and reload the page. Select a month, check receipts and totals, then choose **Full year**. A month with no paid receipts should show an empty state. No new payment is needed.
- [ ] **Reconnect.** With the Live QR open, disconnect the display computer from the network. The code should clear when the browser reports it is offline. Reconnect and expect a fresh code. Close the display when finished.

## Only when applicable

- If Android blocks notifications, try **Profile → Expiry reminders → Notification settings**. Allow notifications only if you want them, then return and check the switch. A real delivery requires a scheduled monthly reminder and may be delayed by Android.
- With an expired or exhausted test membership, check that Home offers **Refresh membership**. A final visit used today should still show **Return today**. After a legitimate renewal or top-up, refresh to see the check-in action. Avoid recording a payment solely for testing on a live account.
- If you have a separate staff account, verify that opening Revenue directly returns you to Attendance and that the Staff and Revenue tabs are absent.

## Automated coverage

Build 15 passed 68 Flutter tests, 37 web tests and 348 local database assertions. The database tests cover expiry, renewals, duplicate entry, midnight boundaries, revocation, roles and permissions. Android emulator storage checks used synthetic accounts. Browser checks used sample data for signed-in roles and the deployed site for signed-out routes. These checks leave real hardware behavior and signed-in hosted data for the main pass.

Use the [release checklist](test-checklist.md) for outstanding device, accessibility and operational checks before any public launch.
