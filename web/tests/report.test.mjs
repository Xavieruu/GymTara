import test from 'node:test'
import assert from 'node:assert/strict'
import { today, range } from '../src/features/attendance/report.ts'

test('Manila midnight and Monday start across years', () => {
  assert.equal(today(Date.parse('2025-12-31T16:00:00Z')), '2026-01-01')
  const week = range('week', '2026-01-04')
  assert.equal(week.start, '2025-12-29')
  assert.equal(week.next, '2026-01-05')
  assert.equal(week.labels[0], 'Mon')
})
test('leap year, month and hour slots align with SQL', () => {
  const feb = range('month', '2024-02-29')
  assert.equal(feb.labels.length, 29)
  assert.equal(feb.next, '2024-03-01')
  assert.equal(range('year', '2024-02-29').previous, '2023-01-01')
  assert.equal(range('day', '2024-03-01').previous, '2024-02-29')
  assert.equal(range('day', '2024-03-01').labels.length, 24)
})
