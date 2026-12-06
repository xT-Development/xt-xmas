<script lang="ts">
  // Admin page, Players tab: everyone online with their karma, a bar, their tier and a karma setter.
  import { Check, LoaderCircle, TriangleAlert } from '@lucide/svelte'
  import { rpc } from '../lib/nui'
  import { errorText, list, t, tierTone } from '../lib/store.svelte'
  import type { AdminPlayer, AdminState } from '../lib/types'
  import Fmt from './Fmt.svelte'

  let { admin }: { admin: AdminState } = $props()

  let drafts = $state<Record<number, number | null>>({})
  let busyId = $state<number | null>(null)
  let savedId = $state<number | null>(null)
  let error = $state('')

  const max = $derived(admin.karmaMax ?? 100)
  const players = $derived(list(admin.players))
  const pct = (v: number) => (max > 0 ? Math.max(0, Math.min(100, (v / max) * 100)) : 0)

  $effect.pre(() => {
    drafts = Object.fromEntries(list(admin.players).map((p) => [p.id, p.karma]))
  })

  const valid = (p: AdminPlayer) => {
    const v = drafts[p.id]
    return typeof v === 'number' && Number.isInteger(v) && v >= 0 && v <= max && v !== p.karma
  }

  async function setKarma(p: AdminPlayer) {
    if (!valid(p) || busyId !== null) return
    busyId = p.id
    savedId = null
    error = ''

    const res = await rpc('adminSetKarma', { target: p.id, karma: drafts[p.id] as number })
    busyId = null
    if (!res.success) {
      error = res.error ?? 'error.failed'
      return
    }

    const row = list(admin.players).find((x) => x.id === res.player.id)
    if (row) Object.assign(row, res.player)
    drafts[res.player.id] = res.player.karma
    savedId = res.player.id
  }
</script>

<section class="card players">
  <div class="card__head">
    <h2 class="h display">{t('ui.admin.players')}</h2>
    <span class="label"><Fmt key="ui.admin.online" args={[players.length]} /></span>
  </div>
  {#if players.length === 0}
    <p class="empty">{t('ui.admin.empty')}</p>
  {:else}
    <div class="scroll">
      <table class="ptable">
        <thead>
          <tr>
            <th>{t('ui.admin.id')}</th>
            <th>{t('ui.admin.name')}</th>
            <th colspan="2">{t('ui.admin.karma')}</th>
            <th>{t('ui.admin.tier')}</th>
            <th></th>
          </tr>
        </thead>
        <tbody>
          {#each players as p (p.id)}
            <tr>
              <td class="id mono">{p.id}</td>
              <td class="name" title={p.name}>{p.name}</td>
              <td class="kbar" aria-hidden="true">
                <span class="kbar__track"><i class:bad={p.tier === 'krampus' || p.tier === 'naughty'} class:fav={p.tier === 'favourite'} style:width="{pct(p.karma)}%"></i></span>
              </td>
              <td>
                <input
                  class="input w-[72px]"
                  type="number"
                  min="0"
                  {max}
                  step="1"
                  aria-label="{t('ui.admin.karma')} {p.name}"
                  bind:value={drafts[p.id]}
                  disabled={busyId !== null}
                  oninput={() => (savedId = savedId === p.id ? null : savedId)}
                  onkeydown={(e) => e.key === 'Enter' && setKarma(p)}
                />
              </td>
              <td><span class="badge {tierTone(p.tier)}">{t(`tier.${p.tier}`)}</span></td>
              <td class="act">
                {#if savedId === p.id}
                  <span class="ok saved"><Check size={14} aria-hidden="true" />{t('ui.admin.saved')}</span>
                {:else}
                  <button class="btn btn--sm" type="button" disabled={!valid(p) || busyId !== null} onclick={() => setKarma(p)}>
                    {#if busyId === p.id}<LoaderCircle size={14} class="spinner" aria-hidden="true" />{/if}{t('ui.admin.set')}
                  </button>
                {/if}
              </td>
            </tr>
          {/each}
        </tbody>
      </table>
    </div>
  {/if}
  {#if error}
    <div class="denied" role="alert"><TriangleAlert size={16} aria-hidden="true" />{errorText(error)}</div>
  {/if}
</section>

<style>
  .players { height: 100%; min-height: 0; }
  .scroll { min-height: 0; overflow-y: auto; margin: 0 -16px; }

  .ptable { width: 100%; border-collapse: collapse; font-size: 14px; }
  .ptable th { position: sticky; top: 0; z-index: 1; text-align: left; font-size: 12px; font-weight: 600; color: var(--text-secondary); padding: 8px 10px; border-bottom: 1px solid var(--border); background: var(--surface); }
  .ptable td { padding: 6px 10px; border-bottom: 1px solid var(--border); vertical-align: middle; }
  .ptable tr:last-child td { border-bottom: 0; }
  .ptable th:first-child, .ptable td:first-child { padding-left: 16px; }
  .ptable th:last-child, .ptable td:last-child { padding-right: 16px; }
  .id { color: var(--text-secondary); font-size: 12px; }
  .name { max-width: 0; width: 100%; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .kbar__track { display: block; width: 120px; height: 6px; background: var(--surface-hover); }
  .kbar__track i { display: block; height: 100%; background: var(--green); transition: width var(--dur) var(--ease); }
  .kbar__track i.bad { background: var(--red-ink); }
  .kbar__track i.fav { background: var(--gold); }
  .act { text-align: right; white-space: nowrap; min-width: 84px; }
  .saved { display: inline-flex; align-items: center; gap: 4px; font-size: 13px; font-weight: 600; }
</style>
