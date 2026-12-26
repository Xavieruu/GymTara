import test from 'node:test'
import assert from 'node:assert/strict'
import { startRotation, watchRotation } from '../src/features/tags/rotation.ts'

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

test('offline and hidden displays clear immediately and only resume with fresh codes', async t => {
  t.mock.timers.enable({apis:['setTimeout','Date']})
  const page = Object.assign(new EventTarget(), {hidden:false})
  const browser = Object.assign(new EventTarget(), {navigator:{onLine:false}})
  const requests = [], views = []
  const stop = watchRotation(signal => new Promise(resolve => requests.push({signal,resolve})),
    view => views.push(view), page, browser)
  const change = online => {
    browser.navigator.onLine = online
    browser.dispatchEvent(new Event(online ? 'online' : 'offline'))
  }
  const hide = hidden => {
    page.hidden = hidden
    page.dispatchEvent(new Event('visibilitychange'))
  }
  assert.deepEqual(views.at(-1), {offline:true})
  assert.equal(requests.length, 0)
  change(true)
  requests[0].resolve('first')
  await Promise.resolve()
  assert.equal(views.at(-1).value, 'first')
  change(false)
  assert.deepEqual(views.at(-1), {offline:true})
  t.mock.timers.tick(90_000)
  assert.equal(requests.length, 1)
  change(true)
  hide(true)
  assert.equal(requests[1].signal.aborted, true)
  change(false)
  change(true)
  assert.equal(requests.length, 2)
  hide(false)
  requests[2].resolve('fresh')
  requests[1].resolve('stale')
  await Promise.resolve()
  assert.deepEqual(views.at(-1), {value:'fresh'})
  hide(true)
  assert.deepEqual(views.at(-1), {})
  stop()
  hide(false)
  change(true)
  assert.equal(requests.length, 3)
})
