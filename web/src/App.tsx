import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { BrowserRouter } from 'react-router-dom'
import Router from './app/router'
import { configured } from './lib/supabase'

const client = new QueryClient()

export default function App() {
  if (!configured) return <main className="message"><h1>GymTara setup</h1>
    <p>Set the Supabase URL and anon key in web/.env.local and restart Vite.</p></main>
  return (
    <QueryClientProvider client={client}>
      <BrowserRouter><Router /></BrowserRouter>
    </QueryClientProvider>
  )
}
