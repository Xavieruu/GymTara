import test from 'node:test'
import assert from 'node:assert/strict'
import { MutationObserver, QueryClient, onlineManager } from '@tanstack/react-query'
import { localLogout, onlineWrite } from '../src/lib/onlineWrite.ts'

test('offline staff confirmation never runs on reconnect and a fresh confirmation works', async t => {
  const client = new QueryClient()
  client.mount()
  t.after(() => { client.unmount(); client.clear(); onlineManager.setOnline(true) })
  const calls = []
  const action = new MutationObserver(client, {
    ...onlineWrite, mutationFn: async id => calls.push(id),
  })
  onlineManager.setOnline(false)
  await assert.rejects(action.mutate('offline'), /Reconnect/)
  assert.equal(action.getCurrentResult().isPaused, false)
  onlineManager.setOnline(true)
  await client.resumePausedMutations()
  assert.deepEqual(calls, [])
  await action.mutate('fresh')
  assert.deepEqual(calls, ['fresh'])
})

test('logout runs immediately while offline and is never queued', async t => {
  const client = new QueryClient()
  t.after(() => { client.clear(); onlineManager.setOnline(true) })
  onlineManager.setOnline(false)
  const logout = new MutationObserver(client, { ...localLogout, mutationFn: async () => 'cleared' })
  const result = logout.mutate()
  assert.equal(logout.getCurrentResult().isPaused, false)
  assert.equal(await result, 'cleared')
})
