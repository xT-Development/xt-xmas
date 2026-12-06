// Vite build for the Workshop NUI: Svelte + Tailwind, output to ../ui for ui_page.
import { resolve } from 'node:path'
import { defineConfig } from 'vite'
import { svelte } from '@sveltejs/vite-plugin-svelte'
import tailwindcss from '@tailwindcss/vite'

export default defineConfig({
  base: './',
  plugins: [svelte(), tailwindcss()],
  server: { fs: { allow: ['..'] } },
  build: {
    outDir: resolve(import.meta.dirname, '../ui'),
    emptyOutDir: true,
    assetsInlineLimit: 0,
  },
})
