// Exercises the local email templates, OTPs and password policy with a disposable account.
import { execFileSync } from 'node:child_process'
import { randomUUID } from 'node:crypto'
import { setTimeout as pause } from 'node:timers/promises'
import assert from 'node:assert/strict'

const env = JSON.parse(execFileSync('supabase',['status','-o','json'],{encoding:'utf8'}))
assert.equal(env.API_URL,'http://127.0.0.1:55321')
assert.equal(env.MAILPIT_URL,'http://127.0.0.1:55324')
const email = randomUUID()+'@gymtara.example'
const password = randomUUID()
const updated = randomUUID()
async function auth(path, body, token, expected = 200) {
  const res = await fetch(env.API_URL+'/auth/v1/'+path,{
    method: path === 'user' ? 'PUT' : 'POST', redirect:'error',
    headers:{apikey:env.ANON_KEY,'Content-Type':'application/json',
      ...(token && {Authorization:'Bearer '+token})},
    body:JSON.stringify(body),signal:AbortSignal.timeout(8000),
  })
  assert.equal(res.status,expected,path+' returned '+res.status)
  return res.status === 204 ? null : res.json()
}
async function code(subject) {
  const api = env.MAILPIT_URL+'/api/v1/'
  for (let n=0;n<20;n++) {
    const {messages} = await (await fetch(api+'messages')).json()
    const match = messages.find(m=>m.To.some(t=>t.Address===email) && m.Subject.includes(subject))
    if (match) {
      const {HTML} = await (await fetch(api+'message/'+match.ID)).json()
      const otp = HTML.match(/<strong>(\d{6})<\/strong>/)?.[1]
      assert.ok(otp,'Expected six-digit code in template')
      return otp
    }
    await pause(250)
  }
  throw Error('Local email did not arrive: '+subject)
}
await auth('signup',{email,password})
const signup = await auth('verify',{email,type:'signup',token:await code('GymTara')})
assert.ok(signup.access_token)
await auth('logout',{},signup.access_token,204)
await auth('recover',{email})
const token = await code('Reset')
const session = await auth('verify',{email,type:'recovery',token})
assert.ok(session.access_token)
await auth('user',{password:'short'},session.access_token,422)
await auth('user',{password:updated},session.access_token)
await auth('logout',{},session.access_token,204)
await auth('verify',{email,type:'recovery',token},null,403)
await auth('token?grant_type=password',{email,password},null,400)
const login = await auth('token?grant_type=password',{email,password:updated})
assert.equal(login.user.id,signup.user.id)
await auth('logout',{},login.access_token,204)
console.log('Signup, recovery, weak password rejection, OTP replay rejection, login and logout passed.')
