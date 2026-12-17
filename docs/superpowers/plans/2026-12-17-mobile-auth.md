# GymTara mobile authentication implementation plan

**Goal** — A new member can register, verify an email, confirm adulthood, accept a versioned notice, reach a private home screen, return after restarting, and sign out. Existing demo users keep their profiles and membership history.

**Architecture** — Supabase Auth manages identity. Postgres records consent for the signed-in user. Flutter routes from session and profile state using Riverpod and go_router. The member app uses the normal entry point. The separate NFC experiment stays available.

**Stack** — Flutter on Android, local Supabase Auth and Postgres, local mail catcher, supabase_flutter, flutter_secure_storage, Riverpod and go_router.

**Spec** — [Product flows and privacy](../../../plan.md), [project structure](../../../structure.md), [database rules](../../schema.md), [checklist](../../../tasks.md).

## Scope and defaults

- Keep the hosted project untouched. Use fictional data and local Supabase over USB. Preserve existing migrations, seed data and the four local NFC test receipts observed during Phase 1. Never reset the working database for this flow.
- Use the email OTP fallback from section 5.1. Use an email confirmation code before opening a session for a new password signup. This changes the order relative to phone verification in the original flow. Record the decision in plan.md when implemented. Leave phone_verified false.
- Confirm 18+ before submitting signup. Recheck adulthood and consent on the server once a session exists. Prevent access to member features until the server has accepted both. Do not collect a birthdate or treat self-declaration as proof of age.
- Keep app credentials to the URL and anon key. Never log passwords, codes, tokens or redirect URLs containing credentials. Store session material in secure storage. Keep workout data entirely local. No member role field.
- Staff web login is a separate Phase 1 task. Gym joining, billing, and real check-in decisions remain in later phases. The home screen must not imply a successful gym check-in.

## Review focus

1. An email that is auto-confirmed locally could make the verification test meaningless. Prove signup produces no usable session until confirmation.
2. Restarting before consent must return the user to onboarding.
3. A delayed profile response for user A must never appear after user B signs in.
4. A lost network response after consent must allow a safe retry without rewriting the original acceptance time.
5. Cancelling Google login or receiving a stale callback must leave the user on a usable screen.

## 1. Protect onboarding in Postgres

**Files** — Add a timestamped migration under supabase/migrations/, supabase/tests/onboarding.sql and docs/privacy-notice.md. Update docs/schema.md and web/src/types/database.ts. Reuse the existing Auth-to-profile trigger.

**Interface** — public.accept_onboarding(confirmed_18 boolean, accepted boolean, notice_version text) returns void. Proposed initial notice version is v1. Server chooses the accepted version and timestamps. No caller-supplied profile ID.

- [ ] Write pgTAP checks for anonymous calls, missing, false or null declarations, unconfirmed email, stale version, attempted writes to another profile, and direct updates to protected columns. Assert the accepted user alone changes and a retry preserves both timestamps.
- [ ] Run `supabase test db supabase/tests/onboarding.sql` and confirm the missing function causes failure.
- [ ] Add the function with a fixed search path, fully qualified relations, authenticated-only execution and identity from auth.uid(). Check confirmed email in Auth, reject missing profiles, write all three fields atomically and preserve the first age confirmation. Reject a stale notice before writing. Return success on repeat acceptance of the current version.
- [ ] Draft the development notice explaining data collected, staff visibility, attendance and on-device workouts. Match the displayed version to the RPC. Treat this as prototype copy pending the Phase 5 privacy review.
- [ ] Apply locally with `supabase migration up --local`. Run the full database suite, lint public and private schemas, and regenerate the web types excluding the test-only record_spike RPC. Confirm old and new tests pass. Review the migration separately from UI changes.

## 2. Start the member app and route sessions

**Files** — Update mobile/pubspec.yaml, mobile/pubspec.lock, mobile/lib/main.dart and mobile/test/widget_test.dart. Under mobile/lib/ create core/config/env.dart, core/supabase/supabase_client.dart, core/storage/secure_storage.dart, app/app.dart, app/router.dart, features/auth/data/auth_repository.dart and features/auth/providers/auth_providers.dart.

**Interface** — AuthRepository exposes Stream<String?> userIds(), Future<OnboardingState> loadOnboarding() and Future<void> signOut(). Use a user-scoped provider. The router consumes a single state with loading, signedOut, needsConsent, ready and retryableError cases.

- [ ] Replace the counter smoke test with signed-out startup. Add mobile/test/auth/router_test.dart for missing config, initial session restoration, incomplete consent, network errors, account switches and direct navigation to protected routes.
- [ ] Run `cd mobile && flutter test test/auth/router_test.dart` and confirm the routing cases fail before implementation.
- [ ] Initialize the planned dependencies once. Read SUPABASE_URL and SUPABASE_ANON_KEY from ignored mobile/env.json using --dart-define-from-file. Provide a secure session persistence adapter. Show a clear setup error for empty config.
- [ ] Keep the launch screen until session restoration finishes. Redirect signed-out users to login. Fetch only the current profile. An absent profile or failed read offers retry and sign-out. Invalidate cached state on account changes. Ignore responses tied to a previous session.
- [ ] Re-run the routing and startup tests. Verify protected content never flashes while loading. Keep mobile/lib/main_nfc_spike.dart independent of auth setup.

## 3. Email registration, verification and returning login

**Files** — Update supabase/config.toml and add supabase/templates/confirmation.html. Extend the repository and providers from step 2. Under mobile/lib/features/auth/presentation/screens/ create login_screen.dart, signup_screen.dart and otp_screen.dart. Test in mobile/test/auth/email_flow_test.dart.

**Interface** — Future<void> methods signUp(String email, String password), verifySignup(String email, String code), resendSignup(String email), signIn(String email, String password). Route on a confirmed session, never on a successful HTTP response alone.

- [ ] Test empty fields, password mismatch, age declaration missing, duplicate submit, incorrect credentials, signup awaiting confirmation, bad or expired code, retry after rate limits and resuming an interrupted signup. Assert no credentials are rendered in errors.
- [ ] Run `cd mobile && flutter test test/auth/email_flow_test.dart` and observe the missing flow.
- [ ] Enable local email confirmation and show the signup token in the local confirmation template. Restart local services without resetting data if config requires it. Keep existing rate limits. Verify routing to the local inbox before sending any test message.
- [ ] Build login and registration with clear validation, password visibility controls, loading states, duplicate-submit protection and a way to resume verification. Match password guidance to the configured policy. Use generic account errors. Never store a pending password.
- [ ] Re-run the email tests. Verify with a new fictional address that a wrong code fails, the correct code works and the original password works after logout. Existing confirmed fixtures have no seeded passwords and cannot prove this path.

## 4. Consent, member home and logout

**Files** — Extend the auth repository and providers. Add mobile/lib/features/auth/presentation/screens/consent_screen.dart, mobile/lib/features/home/presentation/screens/home_screen.dart and mobile/test/auth/onboarding_test.dart.

**Interface** — Future<void> acceptOnboarding(bool confirmed18, bool accepted, String version) calls the step 1 RPC. The router refreshes from the saved profile before showing home.

- [ ] Test both unchecked states, refusal, stale notice, interrupted save, duplicate taps, server rejection, session expiry and Android Back after logout. Verify user A's name is absent after switching to B.
- [ ] Run `cd mobile && flutter test test/auth/onboarding_test.dart` and confirm these cases fail.
- [ ] Display the notice and two explicit choices. Allow decline and sign-out. Submit once, reread profile, and return to onboarding on incomplete acceptance. For returning users with current consent, go straight to home.
- [ ] Show the signed-in identity with a neutral fallback for a missing name and a sign-out control. Clear user-specific state and the persisted local session on logout. Remove protected pages from navigation history.
- [ ] Re-run onboarding tests and manually check restart both before and after consent. Verify direct navigation cannot bypass the gate. Future protected server operations must check eligibility independently.

## 5. Google sign-in

**Files** — Update supabase/config.toml, mobile/android/app/src/main/AndroidManifest.xml, the auth repository, provider and login screen. Add mobile/test/auth/google_flow_test.dart. Document setup in mobile/README.md.

**Interface** — Future<void> signInWithGoogle() starts provider login. Completion uses the same restored session and consent router as email.

- [ ] Test provider unavailable, browser cancellation, failed exchange, stale callback, returning user and new user without consent. Run `cd mobile && flutter test test/auth/google_flow_test.dart` before implementation.
- [ ] Check current provider setup and SDK support before selecting the callback configuration. Verify both the Google-to-Supabase redirect and the Supabase-to-Android return path. Keep OAuth secrets server-side and separate the auth callback from the future payment callback.
- [ ] Enable Google only when configured. Keep email usable if provider credentials are absent. Do not use a real personal account or change the hosted project to get around missing test credentials.
- [ ] Re-run the tests. Record a real provider round trip as pending until a configured Google test account succeeds. A simulated callback alone cannot close this task.

## Test order after implementation

1. From the root, run `supabase test db` and `supabase db lint --local --schema public,private`. Require the existing 91 checks and all new checks to pass. From web/ run `npm run lint && npm run build` after type generation.
2. From mobile/ run `flutter analyze`, `flutter test` and `flutter build apk --debug -t lib/main.dart --dart-define-from-file=env.json`. Require a clean analysis, green tests and a built APK.
3. Start local Supabase. Set the ignored mobile/env.json URL to http://127.0.0.1:54321 and use the local anon key. Connect the Android phone, run `adb reverse tcp:54321 tcp:54321`, then from mobile/ run `flutter run -t lib/main.dart --dart-define-from-file=env.json`. Keep any loopback HTTP exception debug-only.
4. Register a fresh fictional address such as member01@gymtara.example. Inspect the local inbox at http://127.0.0.1:54324 on the computer. Try an incorrect code, then the correct one. Expect a single profile with no staff role, membership or payment.
5. Close and reopen before accepting consent. Confirm the user is still gated. Accept both choices and verify age_confirmed_at, consent_version and consent_at on the same profile. Ensure phone_verified remains false.
6. Restart after acceptance, log out, press Back, try a wrong password, then log back in. Disable connectivity during a profile fetch and retry. Switching accounts must never show the prior member's details.
7. For seeded profiles use local email OTP or local password recovery only when that path is available. Keep Jules unassigned and preserve existing payment history. Run Google checks separately when configured.
8. Confirm the NFC spike still builds separately. Record device, date, pass/fail and blockers without codes or tokens. Update tasks.md only for demonstrated flows.

**Completion** — Email registration, session restoration, consent and logout must work on a physical Android phone. Record Google separately. The next independent deliverable is staff web authentication with a gym_staff route guard.
