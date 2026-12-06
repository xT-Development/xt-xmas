<script lang="ts">
  // Rewards tab: shop rows with costs, and a detail pane with have/need, the limit, the tier lock and Redeem.
  import { Check, LoaderCircle, Lock, TriangleAlert } from '@lucide/svelte'
  import { rpc } from '../lib/nui'
  import { app, costOf, errorText, have, list, loadWorkshop, num, prizeAmount, prizeLabel, t, tierTone } from '../lib/store.svelte'
  import type { Workshop } from '../lib/types'
  import Collectible from './Collectible.svelte'
  import Fmt from './Fmt.svelte'
  import PrizeIcon from './PrizeIcon.svelte'

  let { w }: { w: Workshop } = $props()

  let selected = $state('')
  let busy = $state(false)
  let error = $state('')
  let done = $state('')

  const rewards = $derived(list(w.rewards))
  const sel = $derived(rewards.find((r) => r.id === selected) ?? rewards[0])
  const short = $derived(sel ? costOf(sel.cost).some(([id, n]) => have(id) < n) : false)
  const soldOut = $derived(sel ? sel.bought >= sel.limit : false)
  const same = (s: string) => s.toLowerCase().replace(/s$/, '')

  function pick(id: string) {
    if (busy) return
    selected = id
    error = ''
    done = ''
  }

  async function redeem() {
    if (!sel || busy) return
    const id = sel.id
    busy = true
    error = ''
    done = ''

    const res = await rpc('redeem', id)
    busy = false
    if (!res.success) {
      error = res.error ?? 'error.failed'
      return
    }

    const shop = app.workshop
    if (shop) {
      shop.balances = res.balances
      const reward = list(shop.rewards).find((r) => r.id === res.reward.id)
      if (reward) reward.bought = res.reward.bought
    }
    done = id
    loadWorkshop(true)
  }
</script>

{#if !sel}
  <p class="empty">{t('ui.rewards.empty')}</p>
{:else}
  <div class="shop">
    <div class="list" role="listbox" aria-label={t('ui.tab.rewards')}>
      {#each rewards as r (r.id)}
        <button class="row" class:dim={r.locked || r.bought >= r.limit} type="button" role="option" aria-selected={r.id === sel.id} onclick={() => pick(r.id)}>
          <span class="row__icon"><PrizeIcon prize={r.prize} size={22} /></span>
          <span class="min-w-0">
            <span class="row__name">{r.label}</span>
            <span class="row__detail">
              {#if r.locked}
                <span class="badge {tierTone(r.minTier) || 'badge--bad'}"><Lock size={12} aria-hidden="true" />{t(`tier.${r.minTier}`)}</span>
              {:else if r.minTier}
                <span class="badge {tierTone(r.minTier)}">{t(`tier.${r.minTier}`)}</span>
              {/if}
              {#if r.bought >= r.limit}
                <span class="badge badge--muted">{t('ui.rewards.sold_out')}</span>
              {:else}
                <span><Fmt key="ui.rewards.redeemed" args={[r.bought, r.limit]} /></span>
              {/if}
            </span>
          </span>
          <span class="cost">
            {#each costOf(r.cost) as [id, n] (id)}
              <span><Collectible {id} size={14} /><span class="mono">{num(n)}</span></span>
            {/each}
          </span>
        </button>
      {/each}
    </div>

    <div class="card detail">
      <div class="art">
        <PrizeIcon prize={sel.prize} size={96} />
        <span class="art__amount mono">{prizeAmount(sel.prize)}</span>
      </div>
      <div>
        <h2 class="h display">{sel.label}</h2>
        {#if same(prizeLabel(sel.prize)) !== same(sel.label)}<p class="body">{prizeLabel(sel.prize)}</p>{/if}
      </div>
      <table class="need">
        <thead>
          <tr><th>{t('ui.rewards.turn_in')}</th><th class="r">{t('ui.rewards.have')}</th><th class="r">{t('ui.rewards.need')}</th></tr>
        </thead>
        <tbody>
          {#each costOf(sel.cost) as [id, n] (id)}
            <tr>
              <td><span class="inline-flex items-center gap-1.5"><Collectible {id} size={14} tint />{t(`collectible.${id}`)}</span></td>
              <td class="r mono" class:warn={have(id) < n}>
                {#if have(id) < n}<TriangleAlert size={12} class="inline align-[-1px] mr-1" aria-hidden="true" />{/if}{num(have(id))}
              </td>
              <td class="r mono">{num(n)}</td>
            </tr>
          {/each}
        </tbody>
      </table>
      <div class="split"><span><Fmt key="ui.rewards.redeemed" args={[sel.bought, sel.limit]} /></span></div>
      <div class="hint" aria-live="polite">
        {#if error}
          <div class="denied" role="alert"><TriangleAlert size={16} aria-hidden="true" />{errorText(error)}</div>
        {:else if done === sel.id}
          <p class="ok"><Check size={14} aria-hidden="true" />{t('notify.redeemed')}</p>
        {:else if sel.locked}
          <p class="lock"><Lock size={14} aria-hidden="true" />{t('ui.rewards.locked', t(`tier.${sel.minTier}`))}</p>
        {:else if soldOut}
          <p>{t('ui.rewards.sold_out')}</p>
        {:else if short}
          <p class="warn"><TriangleAlert size={14} aria-hidden="true" />{t('ui.rewards.short')}</p>
        {/if}
      </div>
      <button class="btn btn--primary w-full" type="button" disabled={busy || sel.locked || soldOut || short} onclick={redeem}>
        {#if busy}<LoaderCircle size={16} class="spinner" aria-hidden="true" />{/if}{t('ui.rewards.redeem')}
      </button>
    </div>
  </div>
{/if}

<style>
  .shop { display: grid; grid-template-columns: minmax(0, 1fr) 340px; gap: 12px; height: 100%; }

  .list { border: 1px solid var(--border); background: var(--surface-raised); overflow-y: auto; align-self: stretch; max-height: 100%; }
  .row { display: grid; grid-template-columns: 34px minmax(0, 1fr) auto; gap: 12px; align-items: center; width: 100%; text-align: left; padding: 8px 14px; border-bottom: 1px solid var(--border); transition: background var(--dur) var(--ease); }
  .row:last-child { border-bottom: 0; }
  .row:hover { background: var(--surface-hover); }
  .row:focus-visible { outline: none; box-shadow: var(--focus); }
  .row[aria-selected='true'] { background: var(--green-tint); box-shadow: inset 3px 0 0 var(--green); }
  .row__icon { width: 34px; height: 34px; display: grid; place-items: center; background: var(--surface); border: 1px solid var(--border); color: var(--text-secondary); }
  .row__name { display: block; font-size: 15px; font-weight: 600; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .row__detail { min-height: 22px; font-size: 13px; color: var(--text-secondary); display: flex; gap: 8px; align-items: center; flex-wrap: wrap; margin-top: 2px; }
  .row[aria-selected='true'] .row__detail { color: var(--text-primary); }
  .row[aria-selected='true'] .badge { color: var(--text-primary); }
  .cost { display: flex; gap: 10px; justify-content: flex-end; align-items: center; color: var(--gold); font-size: 13px; }
  .cost > span { display: inline-flex; align-items: center; gap: 4px; }
  .row.dim .row__name, .row.dim .cost { color: var(--text-secondary); }

  .detail { gap: 12px; overflow-y: auto; }
  .art { flex: none; height: 176px; padding: 12px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 12px; background: var(--surface); border: 1px solid var(--border); color: var(--text-secondary); }
  .art__amount { font-size: 28px; font-weight: 500; line-height: 1; color: var(--text-primary); }

  .need { width: 100%; border-collapse: collapse; font-size: 13px; }
  .need th { text-align: left; font-weight: 600; color: var(--text-secondary); padding: 6px 0; border-bottom: 1px solid var(--border); }
  .need td { padding: 7px 0; border-bottom: 1px solid var(--border); }
  .need .r { text-align: right; }

  .hint { flex: 1 1 auto; min-height: 20px; display: flex; flex-direction: column; justify-content: center; font-size: 13px; color: var(--text-secondary); text-align: center; }
  .hint p { display: inline-flex; align-items: center; justify-content: center; gap: 6px; }
  .lock { color: var(--gold); }
</style>
