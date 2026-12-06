<script lang="ts">
  // Advent tab: the 24-door calendar; today's door and catch-up doors open through openAdventDoor.
  import { Check, LoaderCircle, Lock, TriangleAlert } from '@lucide/svelte'
  import { rpc } from '../lib/nui'
  import { app, errorText, list, loadWorkshop, prizeAmount, prizeLabel, t } from '../lib/store.svelte'
  import type { Door, Prize, Workshop } from '../lib/types'
  import PrizeIcon from './PrizeIcon.svelte'

  let { w }: { w: Workshop } = $props()

  let busy = $state<number | null>(null)
  let error = $state('')
  let opened = $state<{ door: number; prize: Prize } | null>(null)

  const doors = $derived(list(w.advent?.doors))
  const canOpen = (d: Door) => d.state === 'open' || d.state === 'catchup'

  const STATUS: Record<Door['state'], string> = {
    claimed: 'ui.advent.claimed',
    open: 'ui.advent.open',
    catchup: 'ui.advent.catchup',
    locked: 'ui.advent.locked',
    missed: 'ui.advent.missed',
  }

  async function open(d: Door) {
    if (!canOpen(d) || busy !== null) return
    busy = d.door
    error = ''
    opened = null

    const res = await rpc('openAdventDoor', d.door)
    busy = null
    if (!res.success) {
      error = res.error ?? 'error.failed'
      return
    }

    const door = list(app.workshop?.advent?.doors).find((x) => x.door === res.door.door)
    if (door) {
      door.state = 'claimed'
      door.prize = res.door.reward
    }
    opened = { door: res.door.door, prize: res.door.reward }
    loadWorkshop(true)
  }
</script>

<div class="advent">
  <div class="head">
    <h2 class="h display">{t('ui.advent.title')}</h2>
    <div class="result" aria-live="polite">
      {#if error}
        <div class="denied" role="alert"><TriangleAlert size={16} aria-hidden="true" />{errorText(error)}</div>
      {:else if opened}
        <p class="opened">
          <Check size={16} aria-hidden="true" />
          <span>{t('notify.advent')}</span>
          <PrizeIcon prize={opened.prize} size={20} />
          <span class="mono amount">{prizeAmount(opened.prize)}</span>
          <span>{prizeLabel(opened.prize)}</span>
        </p>
      {:else}
        <span class="label">{t(doors.length && doors.every((d) => d.state === 'locked') ? 'ui.advent.empty' : 'ui.advent.subtitle')}</span>
      {/if}
    </div>
  </div>

  {#if doors.length === 0}
    <p class="empty">{t('ui.advent.empty')}</p>
  {:else}
    <div class="doors">
      {#each doors as d (d.door)}
        <button
          class="door door--{d.state}"
          type="button"
          disabled={!canOpen(d) || busy !== null}
          aria-label="{t('ui.advent.open')} {d.door}: {t(STATUS[d.state])}"
          title={d.prize ? `${prizeAmount(d.prize)} ${prizeLabel(d.prize)}` : undefined}
          onclick={() => open(d)}
        >
          <span class="door__top">
            <span class="door__n mono">{d.door}</span>
            {#if d.prize}<PrizeIcon prize={d.prize} size={26} />{/if}
          </span>
          {#if d.prize}
            <span class="door__prize">
              <span class="door__amount mono">{prizeAmount(d.prize)}</span>
              <span class="door__label">{prizeLabel(d.prize)}</span>
            </span>
          {/if}
          <span class="door__s">
            {#if busy === d.door}
              <LoaderCircle size={14} class="spinner" aria-hidden="true" />{t('ui.loading')}
            {:else}
              {#if d.state === 'claimed'}<Check size={14} aria-hidden="true" />{/if}
              {#if d.state === 'locked'}
                <Lock size={14} aria-hidden="true" />
              {:else}
                {t(STATUS[d.state])}
              {/if}
            {/if}
          </span>
        </button>
      {/each}
    </div>
  {/if}
</div>

<style>
  .advent { display: flex; flex-direction: column; gap: 12px; min-height: 100%; }
  .head { display: flex; justify-content: space-between; align-items: center; gap: 12px; height: 40px; }

  .result { display: flex; align-items: center; min-width: 0; }
  .opened { display: flex; align-items: center; gap: 8px; font-size: 14px; font-weight: 600; color: var(--green-ink); }
  .amount { color: var(--text-primary); }

  .doors { flex: 1 1 auto; display: grid; grid-template-columns: repeat(8, minmax(0, 1fr)); grid-auto-rows: minmax(96px, 1fr); gap: 8px; }

  .door {
    display: flex; flex-direction: column; justify-content: space-between; align-items: stretch;
    padding: 10px; text-align: left;
    background: var(--surface-raised);
    border: 1px solid var(--border);
    transition: border-color var(--dur) var(--ease), background var(--dur) var(--ease);
  }
  .door:focus-visible { outline: none; box-shadow: var(--focus); }
  .door:disabled { cursor: default; }
  .door__top { display: flex; justify-content: space-between; align-items: flex-start; gap: 4px; }
  .door__n { font-size: 34px; font-weight: 500; line-height: 1; }
  .door__prize { display: flex; flex-direction: column; gap: 3px; min-width: 0; }
  .door__amount { font-size: 15px; font-weight: 500; color: var(--text-primary); }
  .door__label { font-size: 12px; color: var(--text-secondary); overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .door__s { font-size: 12px; font-weight: 600; color: var(--text-secondary); display: inline-flex; gap: 5px; align-items: center; white-space: nowrap; overflow: hidden; }

  .door--claimed { background: var(--surface); }
  .door--claimed .door__n { color: var(--text-secondary); }
  .door--claimed .door__s { color: var(--green-ink); }

  .door--catchup { border-style: dashed; border-color: var(--gold-border); }
  .door--catchup .door__s { color: var(--gold); }
  .door--catchup:hover:enabled { border-color: var(--gold); background: var(--surface-hover); }

  .door--open { background: var(--red-strong); border-color: var(--gold); box-shadow: inset 0 0 0 1px var(--gold); color: var(--text-primary); }
  .door--open .door__s { color: var(--text-primary); }
  .door--open:hover:enabled { background: var(--red); }

  .door--locked, .door--missed { background: transparent; }
  .door--locked .door__n, .door--missed .door__n, .door--locked .door__s, .door--missed .door__s { color: var(--text-muted); }
  .door--locked .door__s { color: var(--text-secondary); }
  .door--locked, .door--locked:disabled { cursor: not-allowed; }
</style>
