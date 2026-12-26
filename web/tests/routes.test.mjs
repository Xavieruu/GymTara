import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'

test('Vercel serves the dashboard on direct visits to all staff and owner routes', () => {
  const read = name => readFileSync(new URL('../'+name,import.meta.url),'utf8')
  const { rewrites } = JSON.parse(read('vercel.json'))
  const routes = [...read('src/app/router.tsx').matchAll(/<Route path="(\/[^"]+)"/g)]
  assert.ok(routes.some(([,path])=>path==='/revenue'))
  for (const [,path] of routes) {
    assert.ok(rewrites.some(rule => rule.destination==='/index.html' && new RegExp('^'+rule.source+'$').test(path)), path)
  }
})
