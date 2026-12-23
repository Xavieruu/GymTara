import test from 'node:test'
import assert from 'node:assert/strict'
import { summarize } from '../src/features/revenue/report.ts'

test('annual and monthly totals preserve integer centavos',()=>{
  const {year,months}=summarize([
    {month_number:1,provider:'cash',centavos:10001,receipts:2},
    {month_number:1,provider:'paymongo',centavos:99,receipts:1},
    {month_number:12,provider:'cash',centavos:500,receipts:1},
  ])
  assert.deepEqual(year,{cash:10501,paymongo:99,total:10600,count:4})
  assert.equal(months[0].total,10100)
  assert.equal(months[11].total,500)
  assert.equal(months[1].count,0)
  assert.equal(summarize([]).year.total,0)
})
