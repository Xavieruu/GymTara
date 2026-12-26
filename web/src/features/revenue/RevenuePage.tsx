import { useState } from 'react'
import { useQuery } from '@tanstack/react-query'
import { today } from '../attendance/report'
import { InfoHeading } from '../../app/Controls'
import { revenue } from './api'
import './revenue.css'

const pesos = new Intl.NumberFormat('en-PH', { style:'currency', currency:'PHP' })
const money = (amount: number) => pesos.format(amount / 100)

export default function RevenuePage() {
  const current = Number(today().slice(0,4))
  const [year,setYear] = useState(current)
  const [month,setMonth] = useState<number | null>(null)
  const report = useQuery({queryKey:['revenue',year],queryFn:()=>revenue(year),retry:false})
  const months = report.data?.months ?? []
  const total = month === null ? report.data?.year : months[month]
  const peak = Math.max(1, ...months.map(m => m.total))
  const period = month === null ? String(year) : months[month]?.name + ' ' + year
  return <section className="panel revenue">
    <div className="section-heading">
      <InfoHeading title="Revenue">Sandbox totals include paid receipts before fees, grouped by Manila date. Pending, cancelled and failed payments are excluded. Retained monthly totals include receipts from deleted accounts.</InfoHeading>
      <div className="year-picker">
        <button aria-label="Previous year" disabled={year <= 2000} onClick={()=>setYear(year-1)}>←</button>
        <strong aria-live="polite">{year}</strong>
        <button aria-label="Next year" disabled={year >= current} onClick={()=>setYear(year+1)}>→</button>
        <button disabled={report.isFetching} onClick={()=>report.refetch()}>Refresh</button>
      </div>
    </div>
    {report.isPending ? <p role="status">Loading receipts…</p> : report.isError
      ? <p role="alert">Couldn’t load revenue. Check your owner access and refresh.</p>
      : total && <>
        <div className="trend-heading">
          <h3 aria-live="polite">{period} · Sandbox receipts</h3>
          <button aria-pressed={month === null} onClick={() => setMonth(null)}>Full year</button>
        </div>
        <div className="revenue-trend" role="group" aria-label="Filter by month">
          {months.map((item,index) =>
            <button key={item.name} aria-pressed={index === month}
              aria-label={item.name + ' ' + year + ' · ' + money(item.total)}
              onClick={() => setMonth(index === month ? null : index)}>
              <span className="bar-space"><span style={{height: (item.total / peak * 100) + '%'}} /></span>
              {item.name}
            </button>)}
        </div>
        <dl>
          <div><dt>Total · {total.count} {total.count === 1 ? 'receipt' : 'receipts'}</dt><dd>{money(total.total)}</dd></div>
          <div><dt>Cash</dt><dd>{money(total.cash)}</dd></div>
          <div><dt>PayMongo test</dt><dd>{money(total.paymongo)}</dd></div>
        </dl>
        {!total.count ? <p role="status">No paid receipts in {period}.</p> :
          <div className="receipt-scroll" tabIndex={0} role="region" aria-label="Monthly revenue breakdown">
            <table>
              <thead><tr><th>Month</th><th>Receipts</th><th>Cash</th><th>PayMongo test</th><th>Total</th></tr></thead>
              <tbody>{months.filter((_,i) => month === null || i === month).map(month =>
                <tr key={month.name}>
                  <th scope="row">{month.name}</th>
                  <td data-label="Receipts">{month.count}</td>
                  <td data-label="Cash">{money(month.cash)}</td>
                  <td data-label="PayMongo test">{money(month.paymongo)}</td>
                  <td data-label="Total"><strong>{money(month.total)}</strong></td>
                </tr>)}</tbody>
            </table>
          </div>}
        <p className="revenue-note">Updated {new Date(report.dataUpdatedAt).toLocaleTimeString('en-PH', { timeZone:'Asia/Manila', hour:'numeric', minute:'2-digit' })} Manila time · Before fees</p>
      </>}
  </section>
}
