export type Display = {value?: string, error?: boolean}

// One active request per display. A hung request must not stall future rotations.
export function startRotation(load: (signal: AbortSignal) => Promise<string>, show: (view: Display) => void) {
  let stopped = false
  let next: number
  let deadline: number
  let current: AbortController | undefined

  function update() {
    const started = Date.now()
    const request = new AbortController()
    current = request

    function retry() {
      if (stopped || current !== request) return
      current = undefined
      clearTimeout(deadline)
      request.abort()
      show({error: true})
      next = setTimeout(update, 5000)
    }

    deadline = setTimeout(retry, 10_000)
    load(request.signal).then(value => {
      if (stopped || current !== request) return
      const elapsed = Date.now() - started
      if (elapsed < 0 || elapsed >= 10_000) return retry()
      clearTimeout(deadline)
      current = undefined
      show({value})
      next = setTimeout(update, 45_000 - elapsed)
    }, retry)
  }

  update()
  return () => {
    stopped = true
    clearTimeout(next)
    clearTimeout(deadline)
    current?.abort()
  }
}
