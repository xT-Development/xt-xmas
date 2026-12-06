<script lang="ts">
  // Loading and error-with-retry block shown while an rpc has nothing to render yet.
  import { LoaderCircle, RotateCw, TriangleAlert } from '@lucide/svelte'
  import { errorText, t } from '../lib/store.svelte'

  let { loading, error, onretry }: { loading: boolean; error: string; onretry: () => void } = $props()
</script>

<div class="status" aria-live="polite">
  {#if loading}
    <LoaderCircle size={22} class="spinner" aria-hidden="true" />
    <p class="body">{t('ui.loading')}</p>
  {:else if error}
    <div class="denied" role="alert"><TriangleAlert size={16} aria-hidden="true" />{errorText(error)}</div>
    <button class="btn" type="button" onclick={onretry}><RotateCw size={16} aria-hidden="true" />{t('ui.retry')}</button>
  {/if}
</div>

<style>
  .status { height: 100%; min-height: 200px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 14px; color: var(--text-secondary); }
</style>
