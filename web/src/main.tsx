import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import './index.css'
import App from './App.tsx'

try {
  if (localStorage.getItem('gymtara.appearance') === 'dark') document.documentElement.dataset.theme = 'dark'
} catch { /* Use the white default when storage is unavailable. */ }

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <App />
  </StrictMode>,
)
