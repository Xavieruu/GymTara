import test from 'node:test'
import assert from 'node:assert/strict'
import { staffRequest } from '../../supabase/functions/_shared/staff.ts'
import { matchesMember, manilaScanTime } from '../src/features/members/member.ts'

const target = 'd1000000-0000-4000-8000-000000000001'
const confirmation = 'a'.repeat(64)
const req = body => new Request('http://localhost', {
  method:'POST', body:JSON.stringify(body), headers:{ Authorization:'Bearer test' },
})
test('cash action rejects extra amounts, missing confirmation and malformed IDs', async () => {
  for (const body of [{target,confirmation,amount:1},{target},{target:'bad',confirmation}]) {
    const res = await staffRequest(req(body),'record_cash','http://localhost','key')
    assert.equal(res.status,400)
  }
})
test('staff request forwards the user session and accepts an exact confirmation', async t => {
  t.mock.method(globalThis,'fetch',async (url,init) => {
    assert.equal(url,'http://localhost/rest/v1/rpc/record_cash')
    assert.equal(init.headers.Authorization,'Bearer test')
    assert.deepEqual(JSON.parse(init.body),{target,confirmation})
    return Response.json(target)
  })
  const res = await staffRequest(req({target,confirmation}),'record_cash','http://localhost','key')
  assert.equal(await res.json(),target)
})
test('directory search supports names, unnamed member codes and status filters', () => {
  const row={membership_id:target,full_name:'Lina Garcia',status:'active'}
  assert.ok(matchesMember(row,' GAR ','active'))
  assert.ok(matchesMember({...row,full_name:null},'D100','all'))
  assert.ok(!matchesMember(row,'Lina','pending'))
  assert.ok(!matchesMember(row,'wrong','all'))
  assert.ok(matchesMember(row,'#D1000001','active'))
  assert.ok(!matchesMember(row,'D1000002','active'))
})

test('payment lookup handles username with or without @ and preserves status filters', () => {
  const row = {membership_id:target, full_name:null, username:'Lina_Fit', status:'pending'}
  assert.ok(matchesMember(row,' @LINA_FIT ','pending'))
  assert.ok(matchesMember(row,'ina_f','all'))
  assert.ok(!matchesMember(row,'@Lina_Fit','active'))
  assert.ok(!matchesMember({...row,username:null},'@Lina_Fit','all'))
})

test('attendance displays seconds so staff can check the actual scan interval', () => {
  assert.equal(manilaScanTime('2026-12-26T06:41:59Z'), '2:41:59 PM')
  assert.equal(manilaScanTime('2026-12-26T06:42:02Z'), '2:42:02 PM')
})
