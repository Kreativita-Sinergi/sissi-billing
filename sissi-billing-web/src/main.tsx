import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import App from './App'
import { installSessionSync } from './lib/session'
import './index.css'

installSessionSync()

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <App />
  </StrictMode>,
)
