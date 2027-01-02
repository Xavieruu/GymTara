#!/usr/bin/env bash
# Use only a fresh local Supabase project. Never reset an existing stack.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
runtime=${CONTAINER_RUNTIME:-docker}
work=$(mktemp -d)
project="GymTaraQA${work##*.}"
cd "$work"
mkdir supabase
cp -r "$root"/supabase/{config.toml,migrations,templates,tests,seed.sql} supabase/
sed -i -e 's/project_id = "GymTara"/project_id = "'"${project}"'"/' -e 's/5432\([0-9]\)/5532\1/g' supabase/config.toml
grep -qx 'project_id = "'"${project}"'"' supabase/config.toml
trap 'supabase stop --no-backup >/dev/null && rm -rf "$work"' EXIT
supabase start -x studio,storage-api,imgproxy,edge-runtime,realtime,postgres-meta,logflare,vector,supavisor >/dev/null
supabase test db
node "$root/tools/qa/auth.mjs"
export QA_PASSWORD=$(node -p "crypto.randomUUID()")
"$runtime" exec -i "supabase_db_$project" psql -U postgres -v ON_ERROR_STOP=1 -v password="$QA_PASSWORD" < "$root/tools/qa/fixtures.sql"
node "$root/tools/qa/load.mjs"
