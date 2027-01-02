import assert from 'node:assert/strict'
import test from 'node:test'
import { staffRequest } from './staff.ts'
import { checkIn } from '../check-in/handler.ts'
import { createPayment } from '../create-payment/handler.ts'

const target = crypto.randomUUID()
const config = { url: 'http://local', anon: 'anon', service: 'server', secret: 'sk_test_fixture' }
const scan = { gym_id: target, tag_id: target, token: 'a'.repeat(32), source: 'qr' }
const request = body => new Request(config.url, {
  method: 'POST', headers: { authorization: 'Bearer private' }, body, duplex: 'half',
})

test('oversized chunked commands are cancelled before reaching any service', async t => {
  const calls = t.mock.method(globalThis, 'fetch', async () => Response.json({}))
  for (const [body, send] of [
    [scan, req => checkIn(req, config)],
    [{plan_id: target}, req => createPayment(req, config)],
    [{target}, req => staffRequest(req, 'get_member_detail', config.url, config.anon)],
  ]) {
    let cancelled = false
    const stream = new ReadableStream({
      start(controller) {
        controller.enqueue(new TextEncoder().encode(JSON.stringify(body)))
        controller.enqueue(new TextEncoder().encode(' '.repeat(2048)))
      },
      cancel() { cancelled = true },
    })
    assert.equal((await send(request(stream))).status, 400)
    assert.equal(cancelled, true)
  }
  assert.equal(calls.mock.callCount(), 0)
})

test('Auth throttling does not sign users out or reach privileged RPCs', async t => {
  const calls = t.mock.method(globalThis, 'fetch', async () => new Response('private', {status: 429}))
  const check = await checkIn(request(JSON.stringify(scan)), config)
  const pay = await createPayment(request(JSON.stringify({plan_id: target})), config)
  for (const res of [check, pay]) {
    assert.equal(res.status, 429)
    assert.equal(res.headers.get('Retry-After'), '60')
    assert.equal(res.headers.get('Cache-Control'), 'no-store')
    assert.doesNotMatch(await res.text(), /private/)
  }
  assert.deepEqual(calls.mock.calls.map(c => c.arguments[0]), Array(2).fill(config.url + '/auth/v1/user'))
})

test('cash timeout is never retried and diagnostics reveal no customer data', async t => {
  const log = t.mock.method(console, 'error', () => {})
  const calls = t.mock.method(globalThis, 'fetch', async () => {
    throw new Error('private ' + target)
  })
  const res = await staffRequest(request(JSON.stringify({target, confirmation: 'a'.repeat(64)})),
    'record_cash', config.url, config.anon)
  assert.equal(res.status, 502)
  assert.deepEqual(await res.json(), {error: 'Request failed'})
  assert.equal(calls.mock.callCount(), 1)
  const options = calls.mock.calls[0].arguments[1]
  assert.ok(options.signal instanceof AbortSignal)
  assert.equal(options.redirect, 'error')
  assert.deepEqual(log.mock.calls.map(c => c.arguments), [[JSON.stringify({operation: 'record_cash', status: 502})]])
})
