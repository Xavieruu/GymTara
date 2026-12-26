import test from 'node:test'
import assert from 'node:assert/strict'
import { busiest, today, range } from '../src/features/attendance/report.ts'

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

test('busiest intervals reflect Manila labels, ties and empty periods', () => {
  assert.equal(busiest('day',['00:00','01:00'],[0,1]),'Busiest hour · 01:00 · 1 check-in')
  assert.equal(busiest('week',['Mon','Tue','Wed'],[3,1,3]),'Busiest days · Mon and 1 more · 3 check-ins each')
  assert.equal(busiest('month',['1','2'],[1,4]),'Busiest day · Day 2 · 4 check-ins')
  assert.equal(busiest('year',['Jan','Feb'],[0,0]),'')
})
