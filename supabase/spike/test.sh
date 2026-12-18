#!/usr/bin/env bash
set -eu
anon=$(supabase status -o json | node -p 'JSON.parse(require("fs").readFileSync(0)).ANON_KEY')
url=http://127.0.0.1:54321/functions/v1/spike-check-in
post() {
  curl -sS -H "Authorization: Bearer $anon" -H "apikey: $anon" \
    -H 'Content-Type: application/json' -d "$1" "$url" "${@:2}"
}
test "$(post '{"gym_id":"bad"}' -o /dev/null -w '%{http_code}')" = 400
receipt=$(post '{"gym_id":"11111111-1111-4111-8111-111111111111","tag_id":"22222222-2222-4222-8222-222222222222"}' |
  node -p 'JSON.parse(require("fs").readFileSync(0)).receipt')
[[ "$receipt" =~ ^[0-9a-f-]{36}$ ]]
test "$(docker exec supabase_db_GymTara psql -U postgres -Atc "select count(*) from nfc_spike.check_ins where id = '$receipt' and tag_id = '22222222-2222-4222-8222-222222222222'")" = 1
echo "Verified local test receipt $receipt"
