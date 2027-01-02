import assert from 'node:assert/strict'
import test from 'node:test'
import { planFields, pesoPrice } from '../src/features/plans/plan.ts'

const monthly = { name: '  Monthly  ', type: 'monthly', price: '19.99', visits: '', active: true }

test('trim names, store exact centavos and discard visits on monthly plans', () => {
  assert.deepEqual(planFields({ ...monthly, visits: '5' }),
    { name: 'Monthly', type: 'monthly', price_centavos: 1999, visits_included: null, is_active: true })
  for (const [price, expected] of [['0', 0], ['0.01', 1], ['1.1', 110], ['21474836.47', 2147483647]]) {
    assert.equal(planFields({ ...monthly, price }).price_centavos, expected)
  }
  assert.equal(pesoPrice(123456), '₱1,234.56')
})

test('reject invalid prices instead of rounding or overflowing', () => {
  for (const price of ['', '1.234', '-1', '1e2', '21474836.48', '2,00']) {
    assert.throws(() => planFields({ ...monthly, price }), /price/i)
  }
  assert.throws(() => planFields({ ...monthly, name: '  ' }), /name/i)
})

test('only positive whole visits are allowed and inactive passes stay inactive', () => {
  const pass = { ...monthly, type: 'per_visit', active: false }
  for (const visits of ['', '-1', '0', '2.5', '2147483648']) {
    assert.throws(() => planFields({ ...pass, visits }), /visits/i)
  }
  assert.deepEqual(planFields({ ...pass, visits: '8' }),
    { name: 'Monthly', type: 'per_visit', price_centavos: 1999, visits_included: 8, is_active: false })
})

test('plan name limit counts trimmed Unicode characters and rejects controls', () => {
  const name = '🏋'.repeat(80)
  assert.equal(planFields({ ...monthly, name: ' ' + name + ' ' }).name, name)
  for (const value of [name + 'x', 'two\nlines', 'tab\tname', 'text\u007fhere']) {
    assert.throws(() => planFields({ ...monthly, name: value }), /name/i)
  }
})
