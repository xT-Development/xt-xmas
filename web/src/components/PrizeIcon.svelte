<script lang="ts">
  // Art for a Prize: the ox_inventory image (gift fallback), a balance glyph, cash or karma.
  import { Banknote, Heart } from '@lucide/svelte'
  import gift from '../static/images/xmas_gift.png'
  import Collectible from './Collectible.svelte'
  import type { Prize } from '../lib/types'

  let { prize, size = 24 }: { prize: Prize; size?: number } = $props()

  let failedFor = $state('')

  const src = $derived(prize.name && failedFor !== prize.name ? `nui://ox_inventory/web/images/${prize.name}.png` : gift)
</script>

{#if prize.kind === 'item'}
  <img {src} alt="" width={size} height={size} onerror={() => (failedFor = prize.name ?? '')} />
{:else if prize.kind === 'balance'}
  <Collectible id={prize.name ?? ''} {size} tint />
{:else if prize.kind === 'money'}
  <span class="money"><Banknote {size} aria-hidden="true" /></span>
{:else}
  <span class="karma"><Heart {size} aria-hidden="true" /></span>
{/if}

<style>
  img { object-fit: contain; }
  .money { display: inline-flex; color: var(--gold); }
  .karma { display: inline-flex; color: var(--green-ink); }
</style>
