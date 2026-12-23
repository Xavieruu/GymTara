import { startRotation, type Display } from './rotation'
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
  const [state, setState] = useState<Display>({})
  useEffect(() => {
    let stop: (() => void) | undefined
    function refresh() {
      stop?.()
      setState({})
      if (!document.hidden) stop = startRotation(signal => rotatingCode(tag, signal), setState)
    }
    refresh()
    document.addEventListener('visibilitychange', refresh)
    return () => {
      document.removeEventListener('visibilitychange', refresh)
      stop?.()
    }
  }, [tag])
  return state
}
