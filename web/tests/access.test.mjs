import assert from 'node:assert/strict'
import test from 'node:test'
import { staffAccess } from '../src/features/auth/access.ts'

const row = { user_id: 'mika', role: 'owner', gyms: { name: 'Silog' } }

test('one staff or owner assignment opens the same dashboard', () => {
  assert.deepEqual(staffAccess('mika', row), { name: 'Silog', role: 'owner' })
  assert.deepEqual(staffAccess('mika', { ...row, role: 'staff' }), { name: 'Silog', role: 'staff' })
})

test('missing, stale or malformed assignments grant no access', () => {
  assert.equal(staffAccess('member', null), null)
  assert.equal(staffAccess('member', row), null)
  assert.equal(staffAccess('mika', { ...row, role: 'admin' }), null)
  assert.equal(staffAccess('mika', { ...row, gyms: null }), null)
})
