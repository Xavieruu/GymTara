# Phase 0 Android tag test

Enable NFC and USB debugging on the Android phone. Connect and authorize
the phone, then run from the repository root.

```sh
cd mobile
flutter run -t lib/main_nfc_spike.dart
```

## Read an existing tag

Choose **Read tag** and hold the phone near the tag. This action never writes.
Expect **GymTara v1 read** and compare both IDs with the original payload.
The reader expects one UTF-8 NDEF Text record containing
`gymtara:v1:<gym_uuid>:<tag_uuid>:<token>`. A URL record is unsupported.
The token stays off-screen. A successful parse says nothing about membership
or whether the token is registered.

## Optional blank tag test

**Write blank tag** writes the public sample from `mobile/lib/core/nfc/test_tag.dart`
to a blank NDEF-formatted NTAG215. Lift the phone, choose **Read tag**,
and tap again. The exact sample reports **Test payload verified.**
Keep test tags writable and use fresh tokens when registering real tags.

## Local test check-in

Use the local Docker stack only. From the repository root, start the stack if
needed with `supabase start`. Run the following in one terminal and leave it open.

```sh
docker exec -i supabase_db_GymTara psql -U postgres -v ON_ERROR_STOP=1 < supabase/spike/setup.sql
docker exec -i supabase_db_GymTara psql -U postgres -v ON_ERROR_STOP=1 < supabase/spike/test.sql
supabase functions serve spike-check-in --env-file supabase/spike/local.env.example
```

In a second terminal, run `bash supabase/spike/run.sh` with one authorized Android
device attached. This forwards port 54321 over USB and builds the debug app
with the local anon key. After reconnecting USB, restore the forwarding with
`adb reverse tcp:54321 tcp:54321`.

Press **Test check-in**, then tap. Record the displayed milliseconds and compare
the receipt with the latest row below. Measure from Android tag discovery to
the app receiving a receipt. The target is under 2,000 ms. Record the first
tap and repeat taps separately. Each request creates a new test row.

```sh
docker exec supabase_db_GymTara psql -U postgres -c 'select * from nfc_spike.check_ins order by checked_in_at desc limit 5'
```

For a synthetic test, run `bash supabase/spike/test.sh`. This checks malformed
input and inserts one test row. The Dart equivalent uses the sample NDEF
message in `mobile/tool/test_local_spike.dart` with the same LOCAL_ANON_KEY
define as the launcher.

Stop the function server with Ctrl+C and remove the USB forwarding with
`adb reverse --remove tcp:54321` when finished.

## Results

- Android 14, model 22021211RG. Developer wrote a custom payload and confirmed
  both IDs in the GymTara reader on the physical phone.
- Local synthetic Dart run returned a receipt in 242 ms. This excludes NFC and USB.
- Physical tap on 2026-12-16 at 20:11:10 Manila time took **209 ms** from
  Android tag discovery to receipt over USB, below the 2,000 ms target.
  Receipt `5af26b7c-04ab-46aa-bf7f-25d1e6a341bc` matched exactly one local
  row with the expected gym and tag IDs. This single local measurement
  excludes hosted network latency, member authentication and access checks.
