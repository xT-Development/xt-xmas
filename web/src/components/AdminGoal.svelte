<script lang="ts">
  // Admin page, Goal & event tab: the city goal's progress, target and spot, and starting or stopping the snowball fight.
  import { onMount } from 'svelte'
  import { Check, LoaderCircle, MapPin, Play, Square, TriangleAlert } from '@lucide/svelte'
  import { rpc } from '../lib/nui'
  import { errorText, list, t } from '../lib/store.svelte'
  import type { AdminState, Goal, LiveEvent } from '../lib/types'
  import Fmt from './Fmt.svelte'

  let { admin }: { admin: AdminState } = $props()

  let draft = $state<{ progress: number | null; target: number | null; spot: number }>({ progress: 0, target: 1, spot: 0 })
  let busy = $state(false)
  let saved = $state(false)
  let error = $state('')

  let eventBusy = $state(false)
  let eventError = $state('')
  let eventName = $state('')
  let eventEnds = $state(0)
  let now = $state(Date.now())

  const whole = (v: number | null, min: number) => typeof v === 'number' && Number.isInteger(v) && v >= min && v <= 100_000_000
  const spots = $derived(list(admin.spots))
  const pct = $derived(admin.goal.target > 0 ? Math.min(100, (admin.goal.progress / admin.goal.target) * 100) : 0)
  const changes = $derived.by(() => {
    const out: { progress?: number; target?: number; spot?: number } = {}
    if (draft.progress !== admin.goal.progress) out.progress = draft.progress as number
    if (draft.target !== admin.goal.target) out.target = draft.target as number
    if (draft.spot && draft.spot !== admin.goal.spot) out.spot = draft.spot
    return out
  })
  const dirty = $derived(Object.keys(changes).length > 0)
  const valid = $derived(dirty && whole(draft.progress, 0) && whole(draft.target, 1))
  const secondsLeft = $derived(Math.max(0, Math.round((eventEnds - now) / 1000)))
  const running = $derived(secondsLeft > 0)
  const clock = $derived(`${Math.floor(secondsLeft / 60)}:${String(secondsLeft % 60).padStart(2, '0')}`)
  const facts = $derived(admin.eventSettings)

  function syncGoal(goal: Goal) {
    draft = { progress: goal.progress, target: goal.target, spot: goal.spot ?? 0 }
  }

  function syncEvent(event?: LiveEvent | null) {
    eventName = event?.name ?? ''
    eventEnds = event ? Date.now() + event.secondsLeft * 1000 : 0
  }

  async function save() {
    if (!valid || busy) return
    busy = true
    saved = false
    error = ''

    const res = await rpc('adminSetGoal', changes)
    busy = false
    if (!res.success) {
      error = res.error ?? 'error.failed'
      return
    }

    admin.goal = res.goal
    syncGoal(res.goal)
    syncEvent(res.event)
    saved = true
  }

  async function start() {
    if (eventBusy || dirty) return
    eventBusy = true
    eventError = ''

    const res = await rpc('adminStartEvent')
    eventBusy = false
    if (!res.success) {
      eventError = res.error ?? 'error.failed'
      return
    }

    syncEvent(res.event)
  }

  async function stop() {
    if (eventBusy) return
    eventBusy = true
    eventError = ''

    const res = await rpc('adminStopEvent')
    eventBusy = false
    if (!res.success && res.error !== 'error.event_off') {
      eventError = res.error ?? 'error.failed'
      return
    }

    syncEvent(null)
  }

  onMount(() => {
    syncGoal(admin.goal)
    syncEvent(admin.event)
    const tick = setInterval(() => (now = Date.now()), 1000)
    return () => clearInterval(tick)
  })
</script>

<div class="stack">
  <section class="card two">
    <div class="side">
      <div class="card__head">
        <h2 class="h display">{t('ui.goal.title')}</h2>
        {#if admin.goal.unlocked}
          <span class="badge"><Check size={12} aria-hidden="true" />{t('ui.admin.reached')}</span>
        {:else}
          <span class="badge badge--muted">{t('ui.admin.not_reached')}</span>
        {/if}
      </div>
      <div class="stat">
        <span class="stat__num display">{Math.floor(pct)}%</span>
        <span class="body"><Fmt key="ui.goal.progress" args={[admin.goal.progress, admin.goal.target]} /></span>
      </div>
      <div class="progress progress--tall"><i class="progress__fill progress__fill--gold" style:width="{pct}%"></i></div>
      <ul class="facts">
        <li>{t('ui.goal.reward')}</li>
        <li><Fmt key="ui.admin.weights" args={[admin.goalWeights?.collect ?? 0, admin.goalWeights?.tree ?? 0]} /></li>
      </ul>
    </div>

    <div class="side">
    <div class="form">
      <label class="field">
        <span class="label">{t('ui.admin.progress')}</span>
        <input class="input" type="number" min="0" max="100000000" step="1" bind:value={draft.progress} disabled={busy} oninput={() => (saved = false)} onkeydown={(e) => e.key === 'Enter' && save()} />
      </label>
      <label class="field">
        <span class="label">{t('ui.admin.target')}</span>
        <input class="input" type="number" min="1" max="100000000" step="1" bind:value={draft.target} disabled={busy} oninput={() => (saved = false)} onkeydown={(e) => e.key === 'Enter' && save()} />
      </label>
      <label class="field field--wide">
        <span class="label">{t('ui.admin.spot')}</span>
        {#if spots.length}
          <select class="input sans" bind:value={draft.spot} disabled={busy} onchange={() => (saved = false)}>
            {#each spots as s (s.id)}<option value={s.id}>{s.name}</option>{/each}
          </select>
        {:else}
          <span class="body warn">{t('ui.admin.no_spots')}</span>
        {/if}
      </label>
    </div>

    <div class="foot">
      {#if error}
        <div class="denied grow" role="alert"><TriangleAlert size={16} aria-hidden="true" />{errorText(error)}</div>
      {:else if saved}
        <span class="label ok inline-flex items-center gap-1 grow"><Check size={14} aria-hidden="true" />{t('ui.admin.saved')}</span>
      {:else}
        <span class="label grow">{t('ui.admin.season_note')}</span>
      {/if}
      <button class="btn btn--sm" type="button" disabled={!valid || busy} onclick={save}>
        {#if busy}<LoaderCircle size={14} class="spinner" aria-hidden="true" />{/if}{t('ui.admin.save')}
      </button>
    </div>
    </div>
  </section>

  <section class="card two">
    <div class="side">
      <div class="card__head">
        <h2 class="h display">{t('ui.admin.event')}</h2>
        {#if running}
          <span class="badge">{t('ui.admin.live')}</span>
        {:else}
          <span class="badge badge--muted">{t('ui.admin.event_off')}</span>
        {/if}
      </div>
      <div class="stat">
        <span class="stat__num display" class:dim={!running}>{running ? clock : `${facts.minutes}:00`}</span>
        <span class="body">{running ? t('ui.admin.left') : t('ui.admin.length')}</span>
      </div>
      <p class="where">
        <MapPin size={14} aria-hidden="true" />
        {#if running}
          <Fmt key="ui.admin.event_on" args={[eventName]} />
        {:else if admin.goal.where}
          <Fmt key="ui.goal.where" args={[admin.goal.where]} />
        {:else}
          {t('ui.admin.no_spots')}
        {/if}
      </p>
    </div>

    <div class="side">
    <ul class="facts">
      <li><Fmt key="ui.admin.fact_zone" args={[facts.radius]} /></li>
      <li><Fmt key="ui.admin.fact_snowballs" args={[facts.snowballs]} /></li>
      <li>{t('ui.admin.fact_auto')}</li>
    </ul>

    <div class="foot">
      {#if eventError}
        <div class="denied grow" role="alert"><TriangleAlert size={16} aria-hidden="true" />{errorText(eventError)}</div>
      {:else if dirty && !running}
        <span class="label grow">{t('ui.admin.save_first')}</span>
      {:else}
        <span class="grow"></span>
      {/if}
      {#if running}
        <button class="btn btn--sm" type="button" disabled={eventBusy} onclick={stop}>
          {#if eventBusy}<LoaderCircle size={14} class="spinner" aria-hidden="true" />{:else}<Square size={14} aria-hidden="true" />{/if}{t('ui.admin.stop')}
        </button>
      {:else}
        <button class="btn btn--sm btn--primary" type="button" disabled={eventBusy || dirty || spots.length === 0} onclick={start}>
          {#if eventBusy}<LoaderCircle size={14} class="spinner" aria-hidden="true" />{:else}<Play size={14} aria-hidden="true" />{/if}{t('ui.admin.start')}
        </button>
      {/if}
    </div>
    </div>
  </section>
</div>

<style>
  .stack { display: flex; flex-direction: column; gap: 12px; height: 100%; }
  .two { flex: 1 1 0; min-height: 0; display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); gap: 28px; }
  .side { display: flex; flex-direction: column; gap: 10px; min-width: 0; }

  .stat { display: flex; align-items: baseline; gap: 12px; }
  .stat__num { font-size: 56px; color: var(--text-primary); }
  .stat__num.dim { color: var(--text-secondary); }
  .progress--tall { height: 12px; }

  .form { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
  .field { display: flex; flex-direction: column; gap: 6px; min-width: 0; }
  .field--wide { grid-column: 1 / -1; }
  .sans { font-family: var(--font-sans); }

  .where { display: flex; align-items: center; gap: 6px; font-size: 14px; font-weight: 600; color: var(--text-primary); }
  .where :global(svg) { color: var(--text-secondary); flex-shrink: 0; }

  .facts { display: flex; flex-direction: column; gap: 6px; padding-top: 10px; border-top: 1px solid var(--border); font-size: 13px; color: var(--text-secondary); }

  .foot { margin-top: auto; display: flex; align-items: center; gap: 10px; }
  .grow { flex: 1 1 auto; min-width: 0; }
</style>
