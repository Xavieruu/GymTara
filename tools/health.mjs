// Read-only smoke check. Run with the same public configuration as Vite.
const { VITE_SUPABASE_URL: url, VITE_SUPABASE_ANON_KEY: apikey } = process.env
if (!url || !apikey || !/^(https:\/\/[^/]+|http:\/\/(localhost|127\.0\.0\.1):\d+)\/?$/.test(url)) {
  throw Error('Set the public Supabase URL and anon or publishable key')
}
for (const [name,path] of [['Auth','/auth/v1/health'],['Database','/rest/v1/rpc/member_dashboard']]) {
  try {
    const res = await fetch(new URL(path,url), {
      method:name === 'Database' ? 'POST' : 'GET',
      headers:{apikey,'Content-Type':'application/json'},body:name === 'Database' ? '{}' : undefined,
      redirect:'error',signal:AbortSignal.timeout(5000),
    })
    // Anonymous callers must reach PostgREST and be denied by PostgreSQL.
    const data = await res.json()
    const ok = name === 'Auth' ? res.ok && Boolean(data.version)
      : [401,403].includes(res.status) && data.code === '42501'
    if (!ok) throw Error('unexpected response')
    console.log(name+' OK')
  } catch {
    console.error(name+' check failed')
    process.exitCode=1
  }
}
