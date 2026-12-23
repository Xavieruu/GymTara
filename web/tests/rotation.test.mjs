import test from 'node:test'
import assert from 'node:assert/strict'
import { startRotation } from '../src/features/tags/rotation.ts'

test('rotation times out, recovers and ignores a late response', async t => {
  t.mock.timers.enable({apis:['setTimeout','Date']})
  let late
  const calls = [], views = []
  const stop = startRotation(signal => {
    calls.push(signal)
    if (calls.length === 2) return new Promise(resolve => {late = resolve})
    return Promise.resolve('code-' + calls.length)
  }, view => views.push(view))
  await Promise.resolve()
  assert.deepEqual(views, [{value:'code-1'}])
  t.mock.timers.tick(45_000)
  assert.equal(calls.length, 2)
  t.mock.timers.tick(10_000)
  assert.equal(calls[1].aborted, true)
  assert.deepEqual(views.at(-1), {error:true})
  t.mock.timers.tick(5000)
  await Promise.resolve()
  late('expired')
  await Promise.resolve()
  assert.deepEqual(views.at(-1), {value:'code-3'})
  stop()
  t.mock.timers.tick(90_000)
  assert.equal(calls.length,3)
})

test('closing the display cancels the pending request without retrying', async t => {
  t.mock.timers.enable({apis:['setTimeout']})
  let signal
  const views = []
  const stop = startRotation(s => {
    signal = s
    return Promise.reject(new Error('offline'))
  }, view => views.push(view))
  stop()
  await Promise.resolve()
  assert.equal(signal.aborted,true)
  t.mock.timers.tick(60_000)
  assert.deepEqual(views,[])
})
