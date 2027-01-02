// Preserve a trailing refresh for arrivals during a slow report. A continuous
// stream must not postpone the first update indefinitely.
export function batchAttendance(refresh: () => Promise<void>, page = document) {
  let timer: number | undefined
  let running = false
  let dirty = false
  let stopped = false

  function schedule() {
    if (stopped || page.hidden) return // React Query refreshes stale data on focus.
    dirty = true
    if (running || timer !== undefined) return
    timer = setTimeout(async () => {
      timer = undefined
      if (stopped || page.hidden) return
      running = true
      dirty = false
      try {
        await refresh()
      } finally {
        running = false
        if (dirty) schedule()
      }
    }, 1000)
  }

  return {
    schedule,
    stop() {
      stopped = true
      clearTimeout(timer)
    },
  }
}
