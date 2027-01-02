# Prototype access review · 2026-12-22

Reviewed migration policies and grants, the hosted Supabase security advisor
and the local transactional test suite. Repeat with `supabase test db` and
`supabase db advisors --remote --type security --level info`. Run database
tests only on the seeded local stack.

| Surface | Enforcement checked |
| --- | --- |
| Profiles and roles | Self profile, restricted editable columns, protected verification fields. Staff read their own assignments. No direct client role writes. |
| Gyms and plans | Membership or assigned gym scopes reads. Owner policies gate configuration. |
| Memberships and payments | Own membership or assigned staff view with separate staff identities. Direct receipt summaries belong to the customer. Audited staff detail and guarded cash routines handle staff access. |
| Tags and attendance | Staff see tag metadata without token hashes. Members see their own attendance. Assigned staff see gym attendance. Service-only scan RPC, separate staff manual entry, server time and duplicate handling. |
| Audit and private tables | Owner reads gym audit. Five private tables deny client access with RLS and no client policies. Hosted advisor reports five informational findings. |
| Customer privacy | Invoker wrappers call narrowly granted functions outside the API schema. Live session, caller identity, current owner approval, recent session for removal, staff and pending payment guards. |
| Rate limits | Validated QR and NFC attempts share 20 slots per rolling minute per account. HTTP 429 asks for 60 seconds. Malformed and unauthenticated requests are rejected before counting. This does not provide network flood protection. Local Auth allows 120 OTP verifications per five minutes per IP with a one-minute resend interval. Check hosted limits separately. New sandbox checkout sessions are limited to five per membership per minute. |

The hosted advisor flags 19 existing authenticated security-definer routines.
Keep the checks inside each routine and test grants after changes.

- Onboarding, profile, membership start and plan selection use caller identity.
- Invitation lookup and acceptance require the caller's verified email.
- Staff roster, invites, revocation, member management and tag registration
  or deactivation require owner access.
- Member lists and details, attendance reports, history, recent attendance,
  cash recording and manual entry require gym assignments. Detail and manual
  actions write audit records.

The local privacy tests also check RLS coverage, anonymous permissions,
protected writes and pinned search paths. These checks do not replace an
independent review. Leaked-password protection remains disabled on hosted
Auth. Review enabling it before public use. Verify accounting obligations,
privacy contact, backup handling and incident drill before launch.
