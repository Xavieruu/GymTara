export const periods = { day: 'Daily', week: 'Weekly', month: 'Monthly', year: 'Yearly' }
export type Period = keyof typeof periods

const iso = (date: Date) => date.toISOString().slice(0, 10)
export const today = (now = Date.now()) => iso(new Date(now + 8 * 3600000))

// Use UTC as a plain calendar so staff browser time zones cannot shift a day.
export function range(period: Period, anchor: string) {
  const date = new Date(anchor + 'T00:00:00Z')
  if (period === 'week') date.setUTCDate(date.getUTCDate() - ((date.getUTCDay() + 6) % 7))
  if (period === 'month' || period === 'year') date.setUTCDate(1)
  if (period === 'year') date.setUTCMonth(0)
  function move(step: number) {
    const d = new Date(date)
    if (period === 'year') d.setUTCFullYear(d.getUTCFullYear() + step)
    else if (period === 'month') d.setUTCMonth(d.getUTCMonth() + step)
    else d.setUTCDate(d.getUTCDate() + step * (period === 'week' ? 7 : 1))
    return d
  }
  const next = move(1)
  const end = new Date(+next - 86400000)
  const labels =
    period === 'day'
      ? Array.from({ length: 24 }, (_, i) => String(i).padStart(2, '0') + ':00')
      : period === 'week'
        ? 'Mon Tue Wed Thu Fri Sat Sun'.split(' ')
        : period === 'month'
          ? Array.from({ length: end.getUTCDate() }, (_, i) => String(i + 1))
          : 'Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec'.split(' ')
  const format = new Intl.DateTimeFormat('en-US', {
    timeZone: 'UTC',
    year: 'numeric',
    month: period === 'year' ? undefined : period === 'month' ? 'long' : 'short',
    day: period === 'day' || period === 'week' ? 'numeric' : undefined,
  })
  return {
    start: iso(date),
    previous: iso(move(-1)),
    next: iso(next),
    labels,
    title: period === 'week' ? format.formatRange(date, end) : format.format(date),
  }
}

// Show ties without making a long list on narrow displays.
export function busiest(period: Period, labels: string[], values: number[]) {
  const high = Math.max(0, ...values)
  if (!high) return ''
  const peaks = labels.filter((_, i) => values[i] === high)
  const unit = {day:'hour', week:'day', month:'day', year:'month'}[period]
  const first = period === 'month' ? 'Day ' + peaks[0] : peaks[0]
  const extra = peaks.length > 1 ? ' and ' + (peaks.length - 1) + ' more' : ''
  const count = high + (high === 1 ? ' check-in' : ' check-ins')
  return 'Busiest ' + unit + (peaks.length > 1 ? 's' : '') + ' · ' + first + extra + ' · ' + count + (extra ? ' each' : '')
}
