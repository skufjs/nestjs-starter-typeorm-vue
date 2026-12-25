import { fileURLToPath, URL } from 'node:url'

import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'
import vueDevTools from 'vite-plugin-vue-devtools'

// https://vite.dev/config/
export default defineConfig({
  plugins: [vue(), vueDevTools()],
  resolve: {
    alias: {
      '@': fileURLToPath(new URL('./src', import.meta.url)),
    },
  },
  // Только для разработки. В production то же самое делает Nginx
  server: {
    // Слушать все адреса контейнера, иначе сайт не откроется с хоста
    host: true,
    port: 5173,
    strictPort: true,
    // Docker на Mac не всегда передаёт событие об изменении файла, поэтому опрос
    watch: { usePolling: true, interval: 500 },
    // /api/users -> http://nestjs-app-...:3000/users
    proxy: {
      '/api': {
        target: process.env.API_URL ?? 'http://localhost:3001',
        rewrite: (path) => path.replace(/^\/api/, ''),
        ws: true,
      },
    },
  },
})
