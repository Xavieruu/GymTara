import { NavLink } from 'react-router-dom'

const destinations = [
  ['dashboard', 'Attendance', 'M3 20h18M6 16V9m6 7V4m6 12v-5'],
  ['members', 'Members', 'M15 20v-2a5 5 0 0 0-5-5H8a5 5 0 0 0-5 5v2M9 10a3.5 3.5 0 1 0 0-7 3.5 3.5 0 1 0 0 7M16 4a3 3 0 0 1 0 6m1 3q4 1 4 6'],
  ['plans', 'Plans', 'M3 5h18v14H3zM3 10h18M7 15h4'],
  ['tags', 'NFC tags', 'M4 6h8v12H4zM16 8q3 4 0 8m3-11q5 7 0 14'],
  ['revenue', 'Revenue', 'M3 7h18v13H3zM4 7V5l14-2v4M21 11h-6v5h6'],
  ['staff', 'Staff', 'M12 2l9 4v5q0 7-9 11-9-4-9-11V6zM8 11l3 3 5-5'],
] as const

export default function DashboardNav({owner}: {owner: boolean}) {
  return <nav aria-label="Dashboard" className={owner ? 'owner' : 'staff'}>
    {destinations.map(([path, label, icon]) => {
      if (!owner && (path === 'revenue' || path === 'staff')) return null
      return <NavLink key={path} to={'/' + path}>
        <svg viewBox="0 0 24 24" width="21" height="21" fill="none" stroke="currentColor"
          strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
          <path d={icon} />
        </svg>
        {label}
      </NavLink>
    })}
  </nav>
}
