# GymTara access and reporting contracts

Use an authenticated Supabase client. Never include a service key in either
client. The [schema](schema.md) documents database roles and private schemas.

| Call | Caller | Contract |
| --- | --- | --- |
| `member_dashboard()` | Customer | Own snapshot. `visits` stays zero after the last debit. `return_today` indicates a billed Manila day on an active pass. Refresh after a scan and on resume. |
| `staff_members()` | Assigned staff or owner | Limited list. A depleted pass remains active during the billed Manila day. No additional visit is granted. |
| `sandbox_revenue(report_year)` | Owner | Calendar years 2000–2100. Each paid monthly group has `month_number`, `provider`, `receipts` and integer `centavos`. Missing groups count as zero. |
| `rotating_qr(target)` | Owner | Active tag UUID. Returns a temporary QR payload. Keep in memory only and refresh after 45 seconds. Server validity is 60 seconds. |
| `check-in` Edge Function | Signed-in member | POST `gym_id`, `tag_id`, `token` and `source` (nfc or qr). The server checks identity and access. Inspect `ok` and `status` even on HTTP 200. HTTP 429 means wait one minute. |

A duplicate within 60 seconds returns the earlier entry. A later same-day
return on a pass records attendance without a second debit. A timeout is
ambiguous. Refresh attendance before retrying. Use the [entrance guide](nfc-check-in.md)
for hardware setup.

Commands to check-in, create-payment and the two staff functions are JSON
objects of at most 2 KiB, including whitespace. HTTP 429 means wait 60 seconds.
A timeout after a write does not tell you whether it committed. Refresh the
member and receipts before confirming again. Staff password recovery uses
email sign-in and Settings. Member password recovery uses a separate temporary
Auth session and a six-digit recovery code.
