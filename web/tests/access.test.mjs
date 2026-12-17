import assert from 'node:assert/strict'
import test from 'node:test'
import { staffAccess } from '../src/features/auth/access.ts'

const row = { user_id: 'mika', gym_id: 'silog', role: 'owner', gyms: { name: 'Silog' } }

test('only the current user’s owner and staff assignments grant access', () => {
  assert.deepEqual(staffAccess('mika', [row, { ...row, gym_id: 'alon', role: 'staff' }]), [
    { id: 'silog', name: 'Silog', role: 'owner' },
    { id: 'alon', name: 'Silog', role: 'staff' },
  ])
})

test('missing, stale or malformed assignments grant no gym access', () => {
  assert.deepEqual(staffAccess('member', []), [])
  assert.deepEqual(staffAccess('member', [row]), [])
  assert.deepEqual(staffAccess('mika', [{ ...row, role: 'admin' }, { ...row, gyms: null }]), [])
})
