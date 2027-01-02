import test from 'node:test'
import assert from 'node:assert/strict'
import { batchAttendance } from '../src/features/attendance/refresh.ts'

test('one hundred arrivals share a report and slow requests get one trailing refresh', async t => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  const requests = []
  const batch = batchAttendance(() => new Promise(resolve => requests.push(resolve)), {hidden:false})
  for (let i = 0; i < 100; i++) {
    batch.schedule()
    t.mock.timers.tick(10)
  }
  assert.equal(requests.length, 1)
  batch.schedule()
  batch.schedule()
  t.mock.timers.tick(3000)
  assert.equal(requests.length, 1)
  requests[0]()
  await Promise.resolve()
  t.mock.timers.tick(1000)
  assert.equal(requests.length, 2)
  batch.schedule()
  batch.stop()
  requests[1]()
  await Promise.resolve()
  t.mock.timers.tick(5000)
  assert.equal(requests.length, 2)
})

test('hidden tabs and late callbacks after navigation do not reload reports', t => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  let calls = 0
  const page = {hidden:false}
  const batch = batchAttendance(async () => { calls++ }, page)
  batch.schedule()
  page.hidden = true
  t.mock.timers.tick(1000)
  batch.schedule()
  page.hidden = false
  batch.stop()
  batch.schedule()
  t.mock.timers.tick(2000)
  assert.equal(calls, 0)
})
