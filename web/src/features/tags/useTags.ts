import { useEffect, useState } from 'react'
import { useQuery, useQueryClient } from '@tanstack/react-query'
import { listTags, registerTag, deactivateTag, rotatingCode } from './api'

const queryKey = ['tags']

export function useTags() {
  const cache = useQueryClient()
  const tags = useQuery({ queryKey, queryFn: listTags, retry: false })
  // Keep the one-time payload out of the query and mutation caches.
  async function save(label: string, id?: string) {
    const payload = id ? await deactivateTag(id) : await registerTag(label)
    void cache.invalidateQueries({ queryKey })
    return payload
  }
  return { tags, save }
}

// Never write the bearer payload to the query cache or browser storage.
export function useRotatingCode(tag: string) {
  const [state, setState] = useState<{value?:string, error?:boolean}>({})
  useEffect(() => {
    let stopped = false
    let timer: number
    let expiry: number
    async function update() {
      const started = Date.now()
      try {
        const value = await rotatingCode(tag)
        if (stopped) return
        const elapsed = Date.now() - started
        if (elapsed >= 45_000) throw new Error('Slow response')
        window.clearTimeout(expiry)
        setState({value})
        expiry = window.setTimeout(() => setState({error:true}), 55_000 - elapsed)
        timer = window.setTimeout(update, 45_000 - elapsed)
      } catch {
        if (stopped) return
        setState({error:true})
        timer = window.setTimeout(update, 5000)
      }
    }
    void update()
    return () => {
      stopped = true
      window.clearTimeout(timer)
      window.clearTimeout(expiry)
    }
  },[tag])
  return state
}
