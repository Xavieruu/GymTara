// Reads credentials from the disposable CLI project only. Never accepts a remote URL.
import { execFileSync } from 'node:child_process'
import { createHmac } from 'node:crypto'
import { setTimeout as pause } from 'node:timers/promises'
import { checkIn } from '../../supabase/functions/check-in/handler.ts'
import assert from 'node:assert/strict'

const env = JSON.parse(execFileSync('supabase', ['status', '-o', 'json'], { encoding: 'utf8' }))
assert.equal(env.API_URL, 'http://127.0.0.1:55321')
const encode = value => Buffer.from(JSON.stringify(value)).toString('base64url')
function session(sub) {
  const data = encode({alg:'HS256',typ:'JWT'}) + '.' +
    encode({sub, role:'authenticated', aud:'authenticated', exp:Math.floor(Date.now()/1000)+600})
  return data + '.' + createHmac('sha256', env.JWT_SECRET).update(data).digest('base64url')
}
const staff = session('a1000000-0000-4000-8000-000000000002')
const members = await Promise.all(Array.from({length:100}, async (_,i) => {
  const id = 'b0000000-0000-4000-8000-' + String(i+1).padStart(12,'0')
  await pause(i*100)
  const response = await fetch(env.API_URL+'/auth/v1/token?grant_type=password',{
    method:'POST',headers:{apikey:env.ANON_KEY,'Content-Type':'application/json'},
    body:JSON.stringify({email:'load'+(i+1)+'@gymtara.example',password:process.env.QA_PASSWORD}),
    signal:AbortSignal.timeout(10000),redirect:'error',
  })
  assert.equal(response.status,200,'Sign-in returned '+response.status)
  const login = await response.json()
  assert.equal(login.user.id,id)
  return {id, token:login.access_token}
}))
console.log('100 password sign-ins passed')
const times = []
let failures = 0
async function request(path, token, verify, body = {}) {
  const start = performance.now()
  try {
    const response = path === 'scan'
      ? await checkIn(new Request(env.API_URL,{method:'POST',headers:{Authorization:'Bearer '+token},
          body:JSON.stringify(body)}),{url:env.API_URL,anon:env.ANON_KEY,service:env.SERVICE_ROLE_KEY})
      : await fetch(env.API_URL+'/rest/v1/'+path, {
      method:body ? 'POST' : 'GET', body:body ? JSON.stringify(body) : undefined,
      headers:{apikey:env.ANON_KEY, Authorization:'Bearer '+token, 'Content-Type':'application/json'},
      signal:AbortSignal.timeout(5000), redirect:'error',
    })
    if (!response.ok) throw Error('HTTP '+response.status)
    if (!verify(await response.json())) throw Error('unexpected data')
  } catch (error) {
    if (++failures <= 3) console.error(path.split('?')[0],error.message)
  } finally { times.push(performance.now()-start) }
}
const since = new Date(Date.now()-28*86400000).toISOString()
async function member({id,token}, i) {
  const dashboard = visits => request('rpc/member_dashboard',token,
    data => data.code === 'B000'+id.slice(-4) && data.visits === visits && data.payments.length === 18)
  await dashboard(8)
  await pause(200+(i*47)%1300)
  await request('check_ins?select=member_id,checked_in_at,source&member_id=eq.'+id+
    '&checked_in_at=gte.'+since+'&order=checked_in_at.desc,id.asc&limit=500',token,
    rows => rows.length >= 13 && rows.every(row => row.member_id === id),null)
  const scan = {gym_id:'ae608191-14f5-48c6-ba3e-0caf44a80a0f',
    tag_id:'f0000000-0000-4000-8000-000000000001',token:'a'.repeat(64),source:i%2?'qr':'nfc'}
  await request('scan',token,
    data => data.status === 'checked_in' && data.visits_remaining === 7,scan)
  await request('scan',token,
    data => data.status === 'duplicate' && data.visits_remaining === 7,scan)
  await dashboard(7)
  for (let poll=0;poll<3;poll++) {
    await pause(15000)
    await dashboard(7)
  }
}
async function desk() {
  for (let i=0;i<10;i++) {
    await request('rpc/staff_members',staff,rows => rows.length >= 100)
    await request('rpc/recent_attendance',staff,rows => rows.length === 10)
    await pause(4500)
  }
}
await Promise.all([...members.map(member),desk()])
times.sort((a,b) => a-b)
const percentile = p => Math.ceil(times[Math.ceil(p*times.length)-1])
console.log({requests:times.length, failures, p50_ms:percentile(.5),p95_ms:percentile(.95),
  p99_ms:percentile(.99),max_ms:percentile(1)})
if (failures || percentile(.95)>1000) process.exitCode=1
