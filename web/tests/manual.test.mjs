import test from 'node:test'
import assert from 'node:assert/strict'
import { entryMessage } from '../src/features/members/member.ts'

test('staff can distinguish a debit, a repeat and a same-day return', () => {
  const result = {
    status: 'checked_in',
    checked_in_at: '2026-12-17T16:05:00Z',
    counts_as_visit: true,
    visits_remaining: 0,
  }
  assert.match(entryMessage(result), /12:05 AM.*0 visits left/)
  assert.match(entryMessage({ ...result, status: 'duplicate' }), /Already checked in.*No new entry/)
  assert.match(entryMessage({ ...result, status: 'return_visit' }), /No visit deducted/)
})
test('denials never read like a successful check-in', () => {
  for (const status of ['pending', 'revoked', 'expired', 'no_visits', 'unknown']) {
    assert.match(entryMessage({ status }), /^No entry/)
  }
})
