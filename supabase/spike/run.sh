#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
anon=$(supabase status -o json | node -p 'JSON.parse(require("fs").readFileSync(0)).ANON_KEY')
[[ "$anon" == eyJ* ]]
adb reverse tcp:54321 tcp:54321
cd mobile
flutter run --no-resident -t lib/main_nfc_spike.dart --dart-define="LOCAL_ANON_KEY=$anon"
