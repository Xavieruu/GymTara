import test from 'node:test'
import assert from 'node:assert/strict'
import {checkIn} from '../../supabase/functions/check-in/handler.ts'

const config={url:'http://local',anon:'anon',service:'server'}
const user='a2000000-0000-4000-8000-000000000001'
const input={gym_id:crypto.randomUUID(),tag_id:crypto.randomUUID(),token:'abc'.repeat(20),source:'nfc'}
const request=(body)=>new Request('http://local',{method:'POST',headers:{Authorization:'Bearer user'},body:JSON.stringify(body)})
test('check-in rejects forged identities, billing and manual source',async t=>{
  const calls=t.mock.method(globalThis,'fetch',async()=>Response.json({}))
  for(const body of [{...input,member_id:user},{...input,counts_as_visit:false},{...input,source:'manual'},{...input,token:''}])
    assert.equal((await checkIn(request(body),config)).status,400)
  assert.equal(calls.mock.callCount(),0)
})
test('invalid session cannot check in',async t=>{
  t.mock.method(globalThis,'fetch',async()=>new Response(null,{status:401}))
  assert.equal((await checkIn(request(input),config)).status,401)
})
test('uses verified identity, sends only a digest to RPC and preserves denial',async t=>{
  const calls=[]
  t.mock.method(globalThis,'fetch',async(url,options)=>{
    calls.push({url,options})
    return Response.json(calls.length===1?{id:user}:{ok:false,status:'pending'})
  })
  const res=await checkIn(request(input),config)
  assert.deepEqual(await res.json(),{ok:false,status:'pending'})
  assert.equal(calls[0].options.headers.Authorization,'Bearer user')
  assert.equal(calls[1].url,'http://local/rest/v1/rpc/perform_check_in')
  const digest=Buffer.from(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(input.token))).toString('hex')
  assert.deepEqual(JSON.parse(calls[1].options.body),{person:user,club:input.gym_id,tag:input.tag_id,digest,method:'nfc'})
})
test('QR fallback preserves the method on the same check-in RPC',async t=>{
  t.mock.method(globalThis,'fetch',async(url,options)=>{
    if (url.endsWith('/auth/v1/user')) return Response.json({id:user})
    assert.equal(JSON.parse(options.body).method,'qr')
    return Response.json({ok:true,status:'duplicate'})
  })
  const res=await checkIn(request({...input,source:'qr'}),config)
  assert.equal((await res.json()).status,'duplicate')
})
test('shared scan limit returns a non-cacheable retry delay',async t=>{
  t.mock.method(globalThis,'fetch',async url=>Response.json(
    url.endsWith('/user')?{id:user}:{ok:false,status:'rate_limited'}))
  const res=await checkIn(request(input),config)
  assert.equal(res.status,429)
  assert.equal(res.headers.get('Retry-After'),'60')
  assert.equal(res.headers.get('Cache-Control'),'no-store')
})
