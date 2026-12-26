export type Display = {value?: string, error?: boolean, offline?: boolean}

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

// A hidden or disconnected display must never resume with its old code.
export function watchRotation(
  load: Parameters<typeof startRotation>[0],
  show: (view: Display) => void,
  page = document,
  browser = window,
) {
  let stop: (() => void) | undefined
  function refresh() {
    stop?.()
    stop = undefined
    const offline = !browser.navigator.onLine
    show(offline ? {offline: true} : {})
    if (!page.hidden && !offline) stop = startRotation(load, show)
  }
  refresh()
  page.addEventListener('visibilitychange', refresh)
  browser.addEventListener('online', refresh)
  browser.addEventListener('offline', refresh)
  return () => {
    page.removeEventListener('visibilitychange', refresh)
    browser.removeEventListener('online', refresh)
    browser.removeEventListener('offline', refresh)
    stop?.()
  }
}
