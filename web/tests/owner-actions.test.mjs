import test from 'node:test'
import assert from 'node:assert/strict'
import {createServer} from 'vite'
import {createElement} from 'react'
import {renderToStaticMarkup} from 'react-dom/server'
import {QueryClient, QueryClientProvider} from '@tanstack/react-query'

test('owner actions name their target and staff cannot see tag controls',async t=>{
  const server=await createServer({configFile:false,envDir:false,define:{'import.meta.env.VITE_SUPABASE_URL':'undefined'},oxc:{jsx:{runtime:'automatic'}},
    server:{middlewareMode:true,hmr:false,watch:null},appType:'custom',optimizeDeps:{noDiscovery:true}})
  t.after(()=>server.close())
  const cache=new QueryClient()
  t.after(()=>cache.clear())
  const render=(page,props)=>renderToStaticMarkup(createElement(QueryClientProvider,{client:cache},createElement(page,props)))
  const {default:Tags}=await server.ssrLoadModule('/src/features/tags/TagsPage.tsx')
  cache.setQueryData(['tags'],['12345678','23456789'].map(id=>({id,label:'Desk',is_active:true})))
  const tags=render(Tags,{owner:true})
  for(const action of ['Live QR for','Show QR for','Deactivate']){
    for (const id of ['12345678','23456789']) assert.ok(tags.includes(`aria-label="${action} Desk, ending ${id}"`))
  }
  assert.doesNotMatch(render(Tags,{owner:false}),/Live QR|Show QR|Deactivate/)
  const {default:Staff}=await server.ssrLoadModule('/src/features/staff/StaffPage.tsx')
  cache.setQueryData(['staff-roster'],[])
  cache.setQueryData(['deletion-requests'],[{account:'Demo',request_id:'1',requested_at:'2026-12-23'}])
  assert.match(render(Staff,{}),/aria-label="Review deletion request for Demo"/)
})
