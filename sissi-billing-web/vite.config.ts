/// <reference types="vitest" />
import { defineConfig, loadEnv } from 'vite'
import react from '@vitejs/plugin-react'
import tailwindcss from '@tailwindcss/vite'
import { VitePWA } from 'vite-plugin-pwa'
import path from 'path'

// Kasir web Sissi Billing. Hasil build disajikan langsung oleh server Go
// (WEB_DIR), jadi di produksi API ada di origin yang sama (`/api/v1`).
// Saat `npm run dev`, `/api` diteruskan ke VITE_API_TARGET (default server lokal).
export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), '')
  const target = env.VITE_API_TARGET || 'http://127.0.0.1:8080'

  return {
    plugins: [
      react(),
      tailwindcss(),
      VitePWA({
        registerType: 'autoUpdate',
        // PC kasir Windows memasang web ini sebagai aplikasi (Chrome/Edge →
        // Instal aplikasi). Hanya app-shell yang di-cache; data selalu dari API.
        workbox: {
          navigateFallback: '/index.html',
          // Berkas (PDF, APK) dan alamat pendek (/tv, /pc, /server, /panduan, /unduh) bukan
          // halaman aplikasi: harus ke jaringan supaya pengalihan Vercel berjalan.
          navigateFallbackDenylist: [/^\/api/, /^\/health/, /^\/(tv|pemilik|pc|server|panduan|unduh)\/?$/, /\.[a-z0-9]+$/i],
          cleanupOutdatedCaches: true,
          globPatterns: ['**/*.{js,css,html,svg,ico,woff2,ttf,wav,png}'],
        },
        includeAssets: ['favicon.svg', 'icon-192.png', 'icon-512.png', 'apple-touch-icon.png'],
        manifest: {
          name: 'Sissi Billing',
          short_name: 'Sissi Billing',
          description: 'Billing rental PlayStation — monitor TV, sesi main, F&B, dan laporan',
          theme_color: '#F1702C',
          background_color: '#F7F5F3',
          display: 'standalone',
          orientation: 'any',
          start_url: '/',
          scope: '/',
          icons: [
            { src: '/icon-192.png', sizes: '192x192', type: 'image/png', purpose: 'any' },
            { src: '/icon-512.png', sizes: '512x512', type: 'image/png', purpose: 'any' },
            { src: '/icon-512.png', sizes: '512x512', type: 'image/png', purpose: 'maskable' },
          ],
        },
      }),
    ],
    resolve: {
      alias: { '@': path.resolve(__dirname, './src') },
    },
    server: {
      port: Number(env.VITE_APP_PORT) || 5173,
      proxy: {
        '/api': { target, changeOrigin: true, ws: true },
        '/health': { target, changeOrigin: true },
      },
    },
    test: {
      environment: 'jsdom',
      globals: true,
      setupFiles: './src/test/setup.ts',
      alias: { '@': path.resolve(__dirname, './src') },
    },
    build: {
      chunkSizeWarningLimit: 700,
      rollupOptions: {
        output: {
          manualChunks(id: string) {
            if (id.includes('node_modules/react/') || id.includes('node_modules/react-dom/') || id.includes('node_modules/react-router')) return 'vendor-react'
            if (id.includes('node_modules/@tanstack/')) return 'vendor-query'
            if (id.includes('node_modules/recharts/') || id.includes('node_modules/d3')) return 'vendor-charts'
            if (id.includes('node_modules/lucide-react/') || id.includes('node_modules/react-hot-toast/') || id.includes('node_modules/@radix-ui/')) return 'vendor-ui'
          },
        },
      },
    },
  }
})
