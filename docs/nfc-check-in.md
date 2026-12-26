# GymTara entrance check-in

## Register or retire a sticker

1. Sign in as an owner and open **NFC tags**. Check the last eight characters
   of the tag ID before changing anything. Staff can view this list.
2. For a new sticker, choose **Add tag**, enter its location, then **Generate
   tag text**. The full payload appears once. Keep it private and clear the
   clipboard after writing. If the text is lost, deactivate that registration
   and start again.
3. In an NFC writing app on Android, write one UTF-8 NDEF **Text** record on an
   NTAG215. Paste the whole value unchanged, with no surrounding spaces,
   extra records or line breaks. A URI record will fail validation.
4. Test on a separate development sticker before mounting. Leave test stickers
   writable. If a permanent read-only lock is wanted, verify a real check-in,
   select the writer's read-only or lock action, tap the same sticker and
   confirm only if you accept that it cannot be rewritten. A write lock
   cannot prevent copying the contents.
5. For a lost or copied sticker, click **Deactivate** and confirm. The old
   payload stops working, and the attendance history remains intact.
   Register a new tag to obtain a new token.

The existing local **Main entrance** registration is separate from the seed.
Use the sticker as written. No need to press **Add tag** again. Since the test
payload has been shared, replace it before using the sticker outside local tests.
A static NFC record can be copied and cannot prove physical presence.

## Test the normal Android app

Start the local Supabase stack and apply migrations with
`supabase migration up --local`. Run `supabase functions serve` and the
[web dashboard](../web/README.md) in separate terminals. For the Android
[development setup](../mobile/README.md), use the normal entry point.

```sh
adb reverse tcp:54321 tcp:54321
cd mobile
flutter run --dart-define-from-file=env.json
```

- Sign in with a fictional account. Choose a plan and use the staff cash
  action if the membership is pending. Only active accounts see **Tap to check in**.
- Open **Attendance** on the dashboard. Enable NFC on the unlocked Android
  phone, tap **Tap to check in**, then hold its back near the sticker.
  The reader waits up to 20 seconds and never writes.
- Confirm the phone displays **Checked in** and the dashboard shows the
  member and Manila timestamp. Compare the visit balance before and after.
- Tap again within 60 seconds. Expect **Already checked in**, the same
  record and no debit. After 60 seconds, another visit on the same Manila
  day is logged without a second debit, even after spending the last visit.
- Monthly members have no debit. Expired, revoked, pending or unregistered
  accounts and invalid or inactive tags cannot create a visit.
- If the connection fails, check recent attendance before retrying. No taps
  are queued offline. Restore USB forwarding after reconnecting.

The normal app calls `check-in`. The [Phase 0 test](nfc-spike.md) uses
`spike-check-in` and separate receipts. It never creates member attendance.

## QR fallback

In **NFC tags** the owner can download a printable QR when creating a tag.
For an existing active tag choose **Show QR** and paste the original NDEF
text. The browser checks the IDs and generates the image locally. The server
checks the secret at entry. If the text was lost, read it from the sticker.
Keep the QR at the desk. Anyone with a photo can copy this static credential.
Deactivating a tag disables its QR too.

On Android choose **Check in → Scan QR code**, allow camera access and point
at the entrance QR. The first QR sighting submits automatically. QR and NFC
share membership, duplicate and daily debit rules. Verify the method in
Attendance and try a second scan within 60 seconds to check duplicate handling.

### Rotating front-desk QR

An owner opens **NFC tags → Live QR** beside an active tag and keeps the
display in view. Customers use the existing Android QR scanner. The browser
requests a fresh code every 45 seconds. Each code is valid for 60 seconds
from server issuance. This overlap allows an in-flight scan to finish.
Closing the display stops refresh. Deactivating its tag blocks further use.

Temporary codes only work with the QR method. The server retains digests
and discards expired rows on the next issuance. A screenshot can still work
within the short validity window. Existing static stickers and printed
codes remain reusable. Keep the owner dashboard under staff control.

When the tab is hidden or the browser reports it is offline, Live QR clears the display and stops requesting codes. It requests a fresh code on
return once online. Failed or stalled requests clear the display after at most ten
seconds and retry after five seconds. The server still enforces expiry.
