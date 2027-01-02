# Operating GymTara for one gym

## Reproduce the capacity check

On 2 January 2027 the local Podman run passed 363 database assertions,
signup and recovery through Mailpit, and 100 password sign-ins. All 820
post-login operations passed. Median latency was 10 ms, p95 was 322 ms,
p99 was 435 ms and the slowest operation took 448 ms. These timings exclude
the login ramp. Hosted capacity remains unverified.

Run `tools/qa/run.sh` from a Linux shell with the Supabase CLI, Docker,
GNU sed and Node 24. For rootless Podman with its socket running use

```sh
DOCKER_HOST="unix://$XDG_RUNTIME_DIR/podman/podman.sock" CONTAINER_RUNTIME=podman tools/qa/run.sh
```

The script starts a disposable project on ports 55320–55329, applies all
migrations and seed data, runs pgTAP and the local inbox recovery test,
then loads fictional records. It removes its own stack on exit. Do not run
the fixture SQL separately in any persistent project.

The scenario uses 100 password logins over ten seconds from one machine,
then 100 concurrent member journeys with 180 previous visits and 18 payments
each. Each reads Home and a four-week calendar, scans twice, verifies exactly
one debit, refreshes Home and polls three more times at 15-second intervals.
One simulated staff JWT reads the feed and directory every 4.5 seconds.
The test fails on a failed login, wrong response, timeout, or a post-login
95th percentile above one second. This is a short burst test. The Node
process runs the actual scan handler against local Auth and PostgREST.
It excludes hosted network and Edge cold starts, Realtime delivery, physical
readers, and third-party email and payment latency.

## Rollout

1. Confirm an accessible backup and check deployed migration history before
   following [cloud setup](cloud.md). Test changes against a staging copy.
   Review existing rows exceeding the new bounds before applying them.
   Constraints marked NOT VALID still reject an update to a legacy invalid
   row. Reconcile exceptions with the owner. Never silently truncate values.
   Schedule index creation outside check-in hours since it can block writes.
2. After correcting exceptions run the following with an authorized database
   connection. No client-facing columns or RPC signatures changed.

   ```sql
   alter table public.profiles validate constraint profile_name_bounds;
   alter table public.profiles validate constraint profile_phone_bounds;
   alter table public.membership_plans validate constraint plan_name_bounds;
   ```

3. Configure Auth before distributing clients. Local limits allow 120 sign-ins
   or signups and 120 code validations per five minutes per IP, 150 refreshes
   per five minutes and 120 SMTP sends per hour with a 60-second resend delay.
   Hosting settings are separate. Check the actual provider quota, expected
   shared Wi-Fi traffic and abuse alerts before adopting those limits.
   Stagger invitations. Avoid raising quotas as a response to unknown traffic.
4. Deploy check-in and staff functions together with their shared modules,
   then web and Android. Only publishable or anon credentials belong in clients.
   Keep SMTP, service and signing secrets in protected runtime settings.
   Rotate exposed credentials and invalidate affected sessions. Keep checkout
   and the NFC spike out of production. A published sandbox checkout can block
   cash until reconciliation. Webhooks and cancellation remain incomplete.
5. From the root, run `node --env-file=web/.env.local tools/health.mjs` with
   the intended public configuration. Expect Auth OK and Database OK. The
   probe checks Auth health and a database denial for an anonymous dashboard
   request. Check the host if either fails twice. Verify password recovery,
   member isolation, role removal, cash receipt and duplicate scans on staging.
   Test Vercel headers and OAuth returns. Update CSP connect-src for any
   custom Supabase host. Keep the owner QR display under staff supervision.
6. Check database connections, CPU, slow queries, Auth 429s, Edge 5xx rates
   and Realtime lag during a staged ramp at 10, 50 and 100 users. Stop if a
   duplicate debit, authorization error, or sustained p95 above one second
   occurs. Log operation, status and time only. Never log tokens, email,
   request bodies, scan codes, exports or checkout links.

Clients use the Data API. During the local run PostgreSQL allowed 100
connections and a sample showed 11 authenticator connections for 100 active
sessions. Check hosted limits separately and reserve headroom for Auth,
Realtime and maintenance. Keep existing pooling. The directory fetches batches
of 500 and renders 20 rows per page. Attendance reports return 12 rows per page.
Payment history is still aggregated per member. Monitor payloads as history
grows and move receipts to separate pages if Home starts to slow down.

## Recovery

Target at most one day of data loss and four hours to restore. Confirm these
targets with the owner. Verify a daily backup exists on the actual plan or
arrange encrypted daily off-host backups with restricted access and a tested
restore. Include Auth, application and private schemas, roles, policies and
migration history. Record Auth settings, templates, Realtime publication,
function versions and secret references separately. Phone-only workouts
are outside the server backup. Review retention against deletion commitments.

Before each migration and quarterly, restore a backup into an isolated target
with email and payments disabled. Use the provider restore path or a compatible
privileged role. Check row totals, grants, ownership, staff isolation, member
balances, recent receipts and Realtime publication. Record elapsed time and
the newest recovered transaction. The local drill restored a PostgreSQL custom
archive into an empty database on the same instance using supabase_admin.
The ordinary postgres role could not restore auth ownership. The drill excluded
publications and verified 18,103 visits, 700 remaining visits across the 100
test accounts, and a member restricted to their own 181 visits.

During an incident pause writes, preserve the current database, restore into
isolation and reconcile desk receipts and visits since the backup before
cutover. Reapply reviewed migrations and service configuration, smoke-test,
then reopen writes. Roll back clients to a compatible release when needed.
Use a forward correction for database changes. Never reset the hosted project.
