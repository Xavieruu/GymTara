import { manilaDate, manilaScanTime, type Visit } from '../member'
import type { ReactNode } from 'react'

export function Visits<T extends Visit>({
  entries,
  total,
  page,
  setPage,
  identity,
}: {
  entries: T[]
  total: number
  page: number
  setPage: (page: number) => void
  identity?: (row: T) => ReactNode
}) {
  const pages = Math.ceil(total / 12)
  return (
    <>
      {entries.length ? (
        <div className="visit-scroll">
          <table className="visits">
            <thead>
              <tr>
                {identity && <th>Member</th>}
                <th>Time</th>
                <th>Date</th>
                <th>Method</th>
                <th>Billable visit</th>
              </tr>
            </thead>
            <tbody>
              {entries.map((row) => (
                <tr key={row.id}>
                  {identity && <td className="visitor">{identity(row)}</td>}
                  <td>
                    <strong>{manilaScanTime(row.checked_in_at)}</strong>
                  </td>
                  <td>{manilaDate(row.checked_in_at)}</td>
                  <td>{row.source === 'manual' ? 'Manual' : row.source.toUpperCase()}</td>
                  <td className="billing">{row.counts_as_visit ? 'Yes' : 'No'}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      ) : (
        <p>No check-ins {identity ? 'in this period' : 'yet'}.</p>
      )}
      {(pages > 1 || page > 0) && (
        <div className="pager">
          <button disabled={!page} onClick={() => setPage(page - 1)}>
            Previous
          </button>
          Page {page + 1} of {pages}
          <button disabled={page + 1 >= pages} onClick={() => setPage(page + 1)}>
            Next
          </button>
        </div>
      )}
    </>
  )
}
