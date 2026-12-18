import test from 'node:test'
import assert from 'node:assert/strict'
import { createPayment } from '../../supabase/functions/create-payment/handler.ts'

const plan = 'c1000000-0000-4000-8000-000000000002'
const buyer = 'a2000000-0000-4000-8000-000000000003'
const payment = 'e1000000-0000-4000-8000-000000000003'
const checkout = 'https://checkout.paymongo.com/cs_sample#test'
const config = { url:'http://local', anon:'anon', service:'server', secret:'sk_test_' + 'fixture' }
const request = (body={plan_id:plan}) => new Request('http://local', {
  method:'POST', headers:{Authorization:'Bearer member'}, body:JSON.stringify(body),
})
const session = {data:{id:'cs_sample',attributes:{checkout_url:checkout,livemode:false}}}
const reservation = {id:payment,amount:35000,name:'Visit pack'}

function mock(t, responses) {
  const calls = []
  t.mock.method(globalThis,'fetch',async (url,options) => {
    calls.push({url,headers:options.headers,body:options.body && JSON.parse(options.body)})
    const data=responses.shift()
    if (data instanceof Error) throw data
    return data instanceof Response ? data : Response.json(data)
  })
  return calls
}

test('checkout uses verified identity, server amount and test credentials only',async t=>{
  const calls=mock(t,[{id:buyer},reservation,session,new Response(null,{status:204})])
  const result=await createPayment(request(),config)
  assert.deepEqual(await result.json(),{payment_id:payment,checkout_url:checkout})
  assert.equal(calls[0].url,'http://local/auth/v1/user')
  assert.equal(calls[0].headers.Authorization,'Bearer member')
  assert.deepEqual(calls[1].body,{buyer,requested_plan:plan})
  assert.equal(calls[1].headers.Authorization,'Bearer server')
  assert.equal(calls[2].url,'https://api.paymongo.com/v2/checkout_sessions')
  assert.equal(calls[2].headers.Authorization,'Basic '+btoa(config.secret+':'))
  const attrs=calls[2].body.data.attributes
  assert.deepEqual(attrs.line_items,[{amount:35000,currency:'PHP',quantity:1,name:'Visit pack'}])
  assert.equal(attrs.reference_number,payment)
  assert.deepEqual(attrs.payment_method_types,['gcash','paymaya'])
  assert.equal(attrs.success_url,'gymtara://payment-return')
  assert.deepEqual(calls[3].body,{payment,session_ref:'cs_sample',hosted_url:checkout})
})

test('no API calls with missing/live keys or extra buyer and price fields',async t=>{
  const calls=mock(t,[])
  for(const secret of ['', 'sk_live_'+'fixture']) {
    assert.equal((await createPayment(request(),{...config,secret})).status,503)
  }
  assert.equal((await createPayment(request({plan_id:plan,buyer,price:1}),config)).status,400)
  assert.equal(calls.length,0)
})

test('invalid user cannot reserve a checkout',async t=>{
  const calls=mock(t,[new Response(null,{status:401})])
  assert.equal((await createPayment(request(),config)).status,401)
  assert.equal(calls.length,1)
})

test('returns existing pending checkout without another provider call',async t=>{
  const calls=mock(t,[{id:buyer},{id:payment,checkout_url:checkout}])
  assert.deepEqual(await (await createPayment(request(),config)).json(),{payment_id:payment,checkout_url:checkout})
  assert.equal(calls.length,2)
})

for (const [label,response] of [
  ['timeout',new Error('timeout')],
  ['declined request',new Response('secret diagnostic',{status:422})],
  ['wrong origin',{data:{id:'cs_test',attributes:{livemode:false,checkout_url:'https://example.org'}}}],
  ['live session',{data:{id:'cs_test',attributes:{livemode:true,checkout_url:checkout}}}],
]) {
  test(label+' releases unpublished checkout without leaking diagnostics',async t=>{
    const calls=mock(t,[{id:buyer},reservation,response,new Response(null,{status:204})])
    const result=await createPayment(request(),config)
    assert.equal(result.status,502)
    assert.deepEqual(calls[3].body,{payment,session_ref:null,hosted_url:null})
    assert.ok(!(await result.text()).includes('diagnostic'))
  })
}

test('never publish an unrecorded URL on database failure',async t=>{
  mock(t,[{id:buyer},reservation,session,new Response(null,{status:500})])
  const result=await createPayment(request(),config)
  assert.equal(result.status,502)
  assert.ok(!(await result.text()).includes(checkout))
})
