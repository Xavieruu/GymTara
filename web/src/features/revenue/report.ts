import type { Database } from '../../types/database'

type Rows = Database['public']['Functions']['sandbox_revenue']['Returns']

export function summarize(rows: Rows) {
  const months = Array.from({length:12}, (_, i) => ({
    name: new Intl.DateTimeFormat('en-PH', { month:'short', timeZone:'UTC' }).format(Date.UTC(2020,i)),
    cash:0, paymongo:0, count:0, total:0,
  }))
  const year = { cash:0, paymongo:0, count:0, total:0 }
  for (const row of rows) {
    const method = row.provider
    if (method !== 'cash' && method !== 'paymongo') throw new Error('Unknown payment provider')
    for (const group of [months[row.month_number - 1], year]) {
      group[method] += row.centavos
      group.total += row.centavos
      group.count += row.receipts
    }
  }
  return { months, year }
}
