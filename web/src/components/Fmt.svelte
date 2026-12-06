<script lang="ts">
  // Renders a %s locale template with numeric arguments set in the mono face.
  import { segments, type Arg } from '../lib/store.svelte'

  let { key, args = [] }: { key: string; args?: Arg[] } = $props()
</script>

{#each segments(key, args) as part, i (i)}{#if part.mono}<span class="mono">{part.text}</span>{:else}{part.text}{/if}{/each}
