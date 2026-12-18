# PayMongo sandbox checkout

The `create-payment` Edge Function starts hosted checkout for a pending membership
with a selected, active, positive-price plan. It requests GCash and Maya through
[PayMongo Hosted Checkout v2](https://docs.paymongo.com/docs/payment-channels-hosted-checkout).
The mobile payment button, verified webhook and provider-side cancellation handling
are separate tasks. Use a disposable fictional member. A published checkout leaves
the membership pending and blocks cash and plan changes until reconciliation.

## Local setup

1. Run `supabase migration up --local` with the local stack running.
2. Set only `PAYMONGO_SECRET_KEY` in the ignored file `supabase/.env` using the
   [PayMongo test key](https://docs.paymongo.com/docs/payment-channels-hosted-checkout-quick-start).
   Keep credentials out of mobile, Vite, chat and version control.
3. Run `supabase functions serve --env-file supabase/.env` from the repository root.
   Restart the existing local functions server if it was already running.

## Request

Use the signed-in member's Supabase client after saving the plan.

```dart
final response = await client.functions.invoke(
  'create-payment',
  body: {'plan_id': selectedPlanId},
);
```

The response contains `payment_id` and `checkout_url`. Keep the full hosted URL
private and preserve its fragment. The server verifies the user with Supabase
Auth, looks up the price in centavos and records the payment ID as PayMongo's
reference number. It stores the provider session ID in `provider_ref`.
Both redirects request `gymtara://payment-return`. Sandbox acceptance of this
custom scheme still needs verification. A return or a browser close never
confirms payment or cancels the session.

## Retries and checks

- A second call resumes a saved pending checkout. A concurrent creation or
  conflicting plan returns HTTP 409. Missing or non-test keys return HTTP 503
  before any payment is created.
- A rejected provider request releases the reservation. A worker interrupted
  before saving the link leaves a provisional `starting:` reference. Retry after
  two minutes to reclaim it. A saved session never expires by this local timer.
- Run `supabase test db` and `cd web && npm test` for the database and HTTP
  handler tests. The HTTP tests simulate PayMongo. No key is required.
