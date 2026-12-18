import { useQuery, useQueryClient } from '@tanstack/react-query'
import { listTags, registerTag, deactivateTag } from './api'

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
