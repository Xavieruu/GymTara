import { useState } from 'react'
import { useQuery } from '@tanstack/react-query'
import { today } from '../attendance/report'
import { revenue } from './api'
import './revenue.css'

const pesos = new Intl.NumberFormat('en-PH', { style:'currency', currency:'PHP' })
const money = (amount: number) => pesos.format(amount / 100)

export default function RevenuePage() {
  const current = Number(today().slice(0,4))
  const [year,setYear] = useState(current)
  const report = useQuery({queryKey:['revenue',year],queryFn:()=>revenue(year),retry:false})
  const total = report.data?.year
  return <section className="panel revenue">
    <div className="section-heading">
      <div><h2>Sandbox revenue</h2>
        <p>Paid receipts only · Manila time · Before fees</p>
      </div>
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
        <dl>
          <div><dt>Total · {total.count} {total.count === 1 ? 'receipt' : 'receipts'}</dt><dd>{money(total.total)}</dd></div>
          <div><dt>Cash</dt><dd>{money(total.cash)}</dd></div>
          <div><dt>PayMongo test</dt><dd>{money(total.paymongo)}</dd></div>
        </dl>
        {!total.count ? <p role="status">No paid receipts in {year}.</p> :
          <div className="receipt-scroll" tabIndex={0} role="region" aria-label="Monthly revenue breakdown">
            <table>
              <thead><tr><th>Month</th><th>Receipts</th><th>Cash</th><th>PayMongo test</th><th>Total</th></tr></thead>
              <tbody>{report.data.months.map(month =>
                <tr key={month.name}>
                  <th scope="row">{month.name}</th>
                  <td data-label="Receipts">{month.count}</td>
                  <td data-label="Cash">{money(month.cash)}</td>
                  <td data-label="PayMongo test">{money(month.paymongo)}</td>
                  <td data-label="Total"><strong>{money(month.total)}</strong></td>
                </tr>)}</tbody>
            </table>
          </div>}
        <p className="revenue-note">Includes monthly totals retained after account deletion. Pending, cancelled and failed payments are excluded.</p>
      </>}
  </section>
}
