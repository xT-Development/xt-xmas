<script lang="ts">
  // Icon for one balance type (candy cane, gingerbread, ornament, coal); tinted per type when asked.
  import { CandyCane, Cookie, Sparkle } from '@lucide/svelte'
  import coal from '../static/images/xmas_coal.png'

  let { id, size = 16, tint = false }: { id: string; size?: number; tint?: boolean } = $props()
</script>

<span class="glyph" class:tint-candy={tint && id === 'candy_cane'} class:tint-cookie={tint && id === 'gingerbread'} class:tint-ornament={tint && id === 'ornament'}>
  {#if id === 'candy_cane'}
    <CandyCane {size} aria-hidden="true" />
  {:else if id === 'gingerbread'}
    <Cookie {size} aria-hidden="true" />
  {:else if id === 'ornament'}
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
      <circle cx="12" cy="14" r="7" />
      <path d="M10 4h4v3h-4z" />
      <path d="M12 2v2" />
      <path d="M6 13c2 1.5 10 1.5 12 0" />
    </svg>
  {:else if id === 'coal'}
    <img src={coal} alt="" width={size} height={size} />
  {:else}
    <Sparkle {size} aria-hidden="true" />
  {/if}
</span>

<style>
  .glyph { display: inline-flex; align-items: center; justify-content: center; flex-shrink: 0; }
  .glyph img { object-fit: contain; transform: scale(1.4); filter: brightness(3); }
  .tint-candy { color: var(--red-ink); }
  .tint-cookie { color: var(--gold); }
  .tint-ornament { color: var(--green-ink); }
</style>
