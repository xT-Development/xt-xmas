<script lang="ts">
  // Overview tab: karma meter with tier zones, today's hunt and balances, today's advent door, the city goal, snowball hits.
  import { CalendarDays, Check, Heart, MapPin } from '@lucide/svelte'
  import { app, have, list, num, prizeAmount, prizeLabel, t, tierTone } from '../lib/store.svelte'
  import type { Workshop } from '../lib/types'
  import Collectible from './Collectible.svelte'
  import Fmt from './Fmt.svelte'

  let { w }: { w: Workshop } = $props()

  const ORDER = ['candy_cane', 'gingerbread', 'ornament', 'coal']

  const pct = (v: number, of: number) => (of > 0 ? Math.max(0, Math.min(100, (v / of) * 100)) : 0)

  const tiers = $derived([...list(w.tiers)].sort((a, b) => a.min - b.min))
  const next = $derived(tiers.find((tier) => tier.min > w.karma))
  const bad = $derived(w.tier === 'krampus' || w.tier === 'naughty')
  const good = $derived(w.tier === 'nice' || w.tier === 'favourite')

  const zones = $derived(
    tiers.map((tier, i) => {
      const end = tiers[i + 1]?.min ?? w.max
      const align = i === 0 ? 'start' : i === tiers.length - 1 ? 'end' : 'mid'
      const at = align === 'start' ? 0 : align === 'end' ? 100 : pct((tier.min + end) / 2, w.max)
      return { id: tier.id, at, align, tick: tier.min > 0 ? pct(tier.min, w.max) : null }
    }),
  )

  const collectibles = $derived.by(() => {
    const ids = new Set([
      ...Object.keys(w.balances ?? {}),
      ...Object.keys(app.locales).filter((k) => k.startsWith('collectible.')).map((k) => k.slice(12)),
    ])
    const rank = (id: string) => (ORDER.includes(id) ? ORDER.indexOf(id) : ORDER.length)
    return [...ids].sort((a, b) => rank(a) - rank(b) || a.localeCompare(b))
  })

  const resetsAt = $derived(
    new Date(w.today.resetsAt * 1000).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', hourCycle: 'h23' }),
  )

  const doors = $derived(list(w.advent?.doors))
  const todayDoor = $derived(doors.find((d) => d.door === w.advent?.today))
  const catchup = $derived(doors.filter((d) => d.state === 'catchup').length)

  const top = $derived(list(w.board?.top))
</script>

<div class="ov">
  <div class="col">
    <section class="card">
      <div class="card__head">
        <h2 class="h display">{t('ui.karma.title')}</h2>
        <span class="badge {tierTone(w.tier)}">{t(`tier.${w.tier}`)}</span>
      </div>
      <p class="score"><Fmt key="ui.karma.of" args={[w.karma, w.max]} /></p>
      <div class="meter" role="meter" aria-valuemin={0} aria-valuemax={w.max} aria-valuenow={w.karma} aria-label={t('ui.karma.title')}>
        <i class="meter__fill" class:bad style:width="{pct(w.karma, w.max)}%"></i>
        {#each zones as zone (zone.id)}
          {#if zone.tick !== null}<s style:left="{zone.tick}%"></s>{/if}
        {/each}
        <u style:left="{pct(w.karma, w.max)}%"></u>
      </div>
      <div class="zones">
        {#each zones as zone (zone.id)}
          <span class="zone zone--{zone.align}" class:on={zone.id === w.tier} style:left="{zone.at}%">{t(`tier.${zone.id}`)}</span>
        {/each}
      </div>
      <div class="santa">
        <span class="santa__icon" class:good><Heart size={16} aria-hidden="true" /></span>
        <p class="body">
          {t(`ui.santa.${w.tier}`)}
          {#if next}<Fmt key="ui.karma.next" args={[next.min - w.karma, t(`tier.${next.id}`)]} />{/if}
        </p>
      </div>
    </section>

    <section class="card grow">
      <div class="card__head">
        <h2 class="h display">{t('ui.hunt.title')}</h2>
        <span class="label"><Fmt key="ui.hunt.resets" args={[{ mono: resetsAt }]} /></span>
      </div>
      <div class="split"><span><Fmt key="ui.hunt.found" args={[w.today.found, w.today.total]} /></span></div>
      <div class="progress"><i class="progress__fill" style:width="{pct(w.today.found, w.today.total)}%"></i></div>
      <div class="tiles">
        {#each collectibles as id (id)}
          <div class="tile">
            <Collectible {id} size={32} tint />
            <span class="tile__value mono">{num(have(id))}</span>
            <span class="label">{t(`collectible.${id}`)}</span>
          </div>
        {/each}
      </div>
    </section>
  </div>

  <div class="col">
    <section class="card grow">
      <div class="card__head">
        <h2 class="h display">{t('ui.advent.title')}</h2>
        {#if catchup > 0}<span class="badge badge--gold">{t('ui.advent.catchup')} <span class="mono">{catchup}</span></span>{/if}
      </div>
      {#if todayDoor}
        <div class="door-cta">
          <span class="door-cta__num mono">{todayDoor.door}</span>
          {#if todayDoor.state === 'claimed'}
            <div class="flex flex-col gap-1">
              <span class="badge self-start"><Check size={12} aria-hidden="true" />{t('ui.advent.claimed')}</span>
              {#if todayDoor.prize}<p class="body"><span class="prize mono">{prizeAmount(todayDoor.prize)}</span> {prizeLabel(todayDoor.prize)}</p>{/if}
            </div>
          {:else}
            <p class="body">{t('ui.advent.today')} · {t('ui.advent.subtitle')}</p>
          {/if}
        </div>
      {:else if doors.length}
        <p class="body">{t(doors.every((d) => d.state === 'locked') ? 'ui.advent.empty' : 'ui.advent.subtitle')}</p>
      {:else}
        <div class="soon"><CalendarDays size={28} aria-hidden="true" /><p class="body">{t('ui.advent.empty')}</p></div>
      {/if}
      {#if doors.length}
        <div class="cal" aria-hidden="true">
          {#each doors as d (d.door)}<span class="cal__d cal__d--{d.state} mono">{d.door}</span>{/each}
        </div>
      {/if}
      {#if todayDoor?.state === 'open'}
        <button class="btn btn--primary" type="button" onclick={() => (app.tab = 'advent')}>
          {t('ui.advent.open')} <span class="mono">{todayDoor.door}</span>
        </button>
      {/if}
    </section>

    <section class="card">
      <div class="card__head">
        <h2 class="h display">{t('ui.goal.title')}</h2>
        <span class="label"><Fmt key="ui.goal.progress" args={[w.goal.progress, w.goal.target]} /></span>
      </div>
      <div class="progress"><i class="progress__fill progress__fill--gold" style:width="{pct(w.goal.progress, w.goal.target)}%"></i></div>
      {#if w.goal.where}
        <p class="where"><MapPin size={14} aria-hidden="true" /><Fmt key="ui.goal.where" args={[w.goal.where]} /></p>
      {/if}
      {#if w.goal.unlocked}
        <p class="body ok flex items-center gap-1.5"><Check size={14} aria-hidden="true" />{t('notify.goal_unlocked')}</p>
      {:else}
        <p class="body">{t('ui.goal.reward')}</p>
      {/if}
    </section>

    <section class="card">
      <div class="card__head">
        <h2 class="h display">{t('ui.board.title')}</h2>
        <span class="label">
          <Fmt key="ui.board.you" args={[w.board?.me?.hits ?? 0]} />{#if w.board?.me?.rank}{' · '}<Fmt key="ui.board.rank" args={[w.board.me.rank]} />{/if}
        </span>
      </div>
      {#if top.length}
        <ol class="board">
          {#each top as row, i (i)}
            <li><span class="mono">{i + 1}</span><span class="board__name">{row.name}</span><span class="mono">{num(row.hits)}</span></li>
          {/each}
        </ol>
      {:else}
        <p class="body">{t('ui.board.empty')}</p>
      {/if}
    </section>
  </div>
</div>

<style>
  .ov { display: grid; grid-template-columns: minmax(0, 1.55fr) minmax(0, 1fr); gap: 12px; min-height: 100%; }
  .col { display: flex; flex-direction: column; gap: 12px; }
  .grow { flex: 1 1 auto; }

  .score { font-size: 15px; color: var(--text-secondary); line-height: 1; }
  .score :global(.mono:first-child) { font-size: 40px; font-weight: 500; color: var(--text-primary); margin-right: 4px; }

  .meter { position: relative; height: 14px; background: var(--surface-hover); }
  .meter__fill { position: absolute; inset: 0 auto 0 0; background: var(--green); transition: width var(--dur) var(--ease); }
  .meter__fill.bad { background: var(--red-ink); }
  .meter s { position: absolute; top: -3px; bottom: -3px; width: 1px; background: var(--text-secondary); }
  .meter u { position: absolute; top: -6px; bottom: -6px; width: 3px; background: var(--text-primary); transform: translateX(-1px); }

  .zones { position: relative; height: 18px; font-size: 12px; font-weight: 600; color: var(--text-secondary); }
  .zone { position: absolute; top: 0; white-space: nowrap; }
  .zone--mid { transform: translateX(-50%); }
  .zone--end { transform: translateX(-100%); }
  .zone.on { color: var(--text-primary); }

  .santa { display: flex; gap: 10px; align-items: flex-start; padding-top: 10px; border-top: 1px solid var(--border); }
  .santa__icon { color: var(--text-secondary); margin-top: 2px; display: inline-flex; }
  .santa__icon.good { color: var(--green-ink); }

  .tiles { flex: 1 1 auto; display: grid; grid-template-columns: repeat(auto-fit, minmax(80px, 1fr)); grid-auto-rows: minmax(96px, 1fr); gap: 8px; }
  .tile { display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 8px; padding: 12px 6px; background: var(--surface); border: 1px solid var(--border); color: var(--text-secondary); text-align: center; }
  .tile__value { font-size: 32px; font-weight: 500; line-height: 1; color: var(--text-primary); }

  .soon { flex: 1 1 auto; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 10px; color: var(--gold); text-align: center; }

  .cal { flex: 1 1 auto; display: grid; grid-template-columns: repeat(8, minmax(0, 1fr)); grid-auto-rows: minmax(24px, 1fr); gap: 4px; }
  .cal__d { display: grid; place-items: center; font-size: 11px; border: 1px solid var(--border); color: var(--text-muted); }
  .cal__d--claimed { background: var(--green-tint); border-color: var(--green-border); color: var(--green-ink); }
  .cal__d--catchup { border-style: dashed; border-color: var(--gold-border); color: var(--gold); }
  .cal__d--open { background: var(--red-strong); border-color: var(--gold); color: var(--text-primary); }

  .door-cta { display: flex; align-items: center; gap: 14px; }
  .door-cta__num { font-size: 44px; line-height: 1; color: var(--gold); }
  .prize { color: var(--text-primary); }

  .where { display: flex; align-items: center; gap: 6px; font-size: 13px; font-weight: 600; color: var(--text-primary); }
  .where :global(svg) { color: var(--text-secondary); }

  .board { display: flex; flex-direction: column; gap: 2px; }
  .board li { display: grid; grid-template-columns: 20px minmax(0, 1fr) auto; gap: 8px; align-items: baseline; font-size: 13px; line-height: 1.3; color: var(--text-secondary); }
  .board__name { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; color: var(--text-primary); }
</style>
