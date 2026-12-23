# Stabilization review · 23 December 2026

Reviewed Phase 6 from `55afe1c` through `8119dff` plus the related entry,
membership, Android and owner workflows. This pass focused on correctness
and recovery. A separate pre-release security and physical-device review remains.

## Priority and outcome

| Priority | Finding | Outcome |
| --- | --- | --- |
| High | A final debit made the pass look expired while the server still allowed a return. | Reproduced with four failing assertions. Staff and Android now follow the billed Manila day. |
| High | A hung request could stop live QR rotation until the operator reopened the display. | Ten-second deadline, cancellation, retry and fresh display on tab return. |
| Medium | Renewal during reminder sync could be missed. Force-stop left an enabled setting with no alarms. | Reconcile the newest date and restore the saved schedule at launch. |
| Medium | Repeated owner action labels obscured the affected account or tag. | Accessible names identify each target. The confirmation also names the account. |
| Medium | New database schemas fell outside existing permission regression checks. | Expanded checks and added an explicit restrictive policy for temporary QR digests. |
| Routine | Attendance refreshes could trigger repeated processing of unchanged workout history. | Reuse results per member and Manila day until saved history changes. |

## Standards

The review identified four issues and one maintenance concern. Reminder
logic crossed UI and data layers, shared workout types lived in a feature's
data folder, the private code table lacked an explicit policy, and the API
and test guides were missing. The reminder lead time was also duplicated
in native scheduling, validation and text. These items were addressed.
The highest priority was preventing lost renewal updates.

## Spec

Two gaps surfaced. Alarm restoration after force-stop was fixed. Remote
push remains open. Android reminders use the last synced plan, so an
offline renewal may leave a stale reminder until sync. Domain-backed app
links remain conditional on a domain. See [remaining checks](test-checklist.md).

## Recovery

Each passing change was pushed separately. Use `git revert <commit>` for
an application rollback and rerun the affected suite before pushing. Reverting
Git does not undo a hosted database migration. Use a new forward migration
with a tested correction and keep previously applied migrations intact.
