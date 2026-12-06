<script lang="ts">
  // Admin page, Locations tab: every placed spot, nearest first, with teleport, move, respawn, rename, delete and add
  import { onMount, type Component } from 'svelte'
  import { Candy, LoaderCircle, Move, Navigation, Pencil, Plus, RotateCcw, Snowflake, Sparkles, Trash2, TreePine, TriangleAlert, X } from '@lucide/svelte'
  import { rpc } from '../lib/nui'
  import { app, errorText, list, t } from '../lib/store.svelte'
  import type { AdminState, Kind, Place, Result } from '../lib/types'
  import Collectible from './Collectible.svelte'
  import Fmt from './Fmt.svelte'
  import Status from './Status.svelte'

  let { admin }: { admin: AdminState } = $props()

  const KINDS: { id: Kind; icon: Component<{ size?: number }> }[] = [
    { id: 'spawns', icon: Candy },
    { id: 'trees', icon: TreePine },
    { id: 'decor', icon: Sparkles },
    { id: 'fights', icon: Snowflake },
  ]

  let places = $state<Place[]>([])
  let models = $state<string[]>([])
  let loading = $state(false)
  let loadError = $state('')
  let error = $state('')
  let busyId = $state<number | null>(null)

  let adding = $state(false)
  let addModel = $state('')
  let addName = $state('')
  let confirmId = $state<number | null>(null)
  let renameId = $state<number | null>(null)
  let renameText = $state('')
  let worldBusy = $state(false)

  const kind = $derived(app.kind)
  const propLabel = (model?: string) => (model ? t(`prop.${model}`) || model : '')
  const title = (p: Place) => p.name ?? (p.model ? propLabel(p.model) : `${t(`places.one.${kind}`)} #${p.id}`)

  let seq = 0

  async function load() {
    const id = ++seq
    loading = true
    loadError = ''
    const res = await rpc('adminPlaces', { kind })
    if (id !== seq) return
    loading = false
    if (!res.success) {
      loadError = res.error ?? 'error.failed'
      return
    }
    places = list(res.places)
    models = list(res.models)
    if (!models.includes(addModel)) addModel = models[0] ?? ''
    if (admin.counts) admin.counts[kind] = places.length
  }

  function pick(next: Kind) {
    if (next === kind) return
    app.kind = next
    adding = false
    confirmId = null
    renameId = null
    error = ''
    places = []
    load()
  }

  async function world(call: () => Promise<Result>) {
    error = ''
    const res = await call()
    if (!res.success) error = res.error ?? 'error.failed'
  }

  const teleport = (p: Place) => world(() => rpc('placeTeleport', { x: p.coords.x, y: p.coords.y, z: p.coords.z }))
  const move = (p: Place) => world(() => rpc('placeMove', { kind, id: p.id, model: p.model, heading: p.coords.w, label: title(p) }))

  function startAdd() {
    error = ''
    if (kind === 'spawns') return world(() => rpc('placeAdd', { kind }))
    adding = !adding
    addName = ''
  }

  const canPlace = $derived(kind === 'fights' ? addName.trim().length > 0 : kind === 'spawns' || Boolean(addModel))

  function place() {
    if (!canPlace) return
    world(() => rpc('placeAdd', { kind, model: kind === 'fights' ? undefined : addModel, name: kind === 'fights' ? addName.trim() : undefined }))
  }

  async function act(p: Place, run: () => Promise<Result>) {
    if (busyId !== null) return
    busyId = p.id
    error = ''
    const res = await run()
    busyId = null
    confirmId = null
    renameId = null
    if (!res.success) {
      error = res.error ?? 'error.failed'
      return
    }
    load()
  }

  const respawn = (p: Place) => act(p, () => rpc('adminRespawnPlace', { kind, id: p.id }))
  const remove = (p: Place) => act(p, () => rpc('adminDeletePlace', { kind, id: p.id }))
  const rename = (p: Place) => renameText.trim() && act(p, () => rpc('adminRenamePlace', { kind, id: p.id, name: renameText.trim() }))

  async function toggleDecor(on: boolean) {
    if (worldBusy) return
    worldBusy = true
    error = ''
    const prev = admin.world.decor
    admin.world.decor = on
    const res = await rpc('adminSetWorld', { decor: on })
    worldBusy = false
    if (!res.success) {
      admin.world.decor = prev
      error = res.error ?? 'error.failed'
      return
    }
    admin.world = res.world
  }

  onMount(load)
</script>

<div class="loc">
  <div class="kinds" role="tablist" aria-label={t('ui.tab.locations')}>
    {#each KINDS as k (k.id)}
      <button class="kind" class:kind--active={kind === k.id} type="button" role="tab" aria-selected={kind === k.id} onclick={() => pick(k.id)}>
        <k.icon size={16} />
        <span>{t(`places.kind.${k.id}`)}</span>
        <span class="kind__count mono">{admin.counts?.[k.id] ?? 0}</span>
      </button>
    {/each}
  </div>

  <section class="card list">
    <div class="bar">
      <p class="body grow">{t(`places.kind_desc.${kind}`)}</p>
      {#if kind === 'decor'}
        <label class="toggle">
          <span>{t('ui.admin.show_decor')}</span>
          <span class="check">
            <input type="checkbox" checked={admin.world.decor} disabled={worldBusy} onchange={(e) => toggleDecor(e.currentTarget.checked)} />
            <span class="check__box"></span>
          </span>
        </label>
      {/if}
      <button class="btn btn--sm btn--primary" type="button" onclick={startAdd} aria-expanded={kind === 'spawns' ? undefined : adding}>
        <Plus size={14} aria-hidden="true" />{t('places.add')}
      </button>
    </div>

    {#if adding && kind !== 'spawns'}
      <div class="add">
        {#if kind === 'fights'}
          <label class="field grow">
            <span class="label">{t('places.name')}</span>
            <input class="input sans" type="text" maxlength="48" bind:value={addName} onkeydown={(e) => e.key === 'Enter' && place()} />
          </label>
        {:else if models.length}
          <label class="field grow">
            <span class="label">{t('places.model')}</span>
            <select class="input sans" bind:value={addModel}>
              {#each models as m (m)}<option value={m}>{propLabel(m)}</option>{/each}
            </select>
          </label>
        {:else}
          <p class="body warn grow">{t('error.no_models')}</p>
        {/if}
        <p class="label hint">{t('places.place_hint')}</p>
        <button class="btn btn--sm" type="button" disabled={!canPlace} onclick={place}>{t('places.place')}</button>
        <button class="btn btn--sm" type="button" aria-label={t('places.cancel')} title={t('places.cancel')} onclick={() => (adding = false)}><X size={14} aria-hidden="true" /></button>
      </div>
    {/if}

    {#if places.length === 0}
      {#if loading || loadError}
        <Status {loading} error={loadError} onretry={load} />
      {:else}
        <p class="empty">{t('places.none')}</p>
      {/if}
    {:else}
      <div class="scroll">
        <table class="ltable">
          <thead>
            <tr>
              <th>{t('ui.admin.id')}</th>
              <th>{t(`places.col.${kind}`)}</th>
              <th class="r">{t('places.away')}</th>
              <th class="r">{t('places.actions')}</th>
            </tr>
          </thead>
          <tbody>
            {#each places as p (p.id)}
              <tr>
                <td class="id mono">{p.id}</td>
                <td class="what">
                  {#if renameId === p.id}
                    <span class="inline">
                      <input class="input sans rename" type="text" maxlength="48" aria-label={t('places.name')} bind:value={renameText} onkeydown={(e) => e.key === 'Enter' && rename(p)} />
                      <button class="btn btn--sm" type="button" disabled={!renameText.trim() || busyId !== null} onclick={() => rename(p)}>{t('ui.admin.save')}</button>
                      <button class="btn btn--sm" type="button" aria-label={t('places.cancel')} title={t('places.cancel')} onclick={() => (renameId = null)}><X size={14} aria-hidden="true" /></button>
                    </span>
                  {:else if kind === 'spawns'}
                    {#if p.item}
                      <span class="inline"><Collectible id={p.item} size={16} tint />{t(`collectible.${p.item}`)}</span>
                    {:else}
                      <span class="muted">{t('places.not_out')}</span>
                    {/if}
                  {:else}
                    {title(p)}
                  {/if}
                </td>
                <td class="r mono dist"><Fmt key="places.distance" args={[p.distance]} /></td>
                <td class="act">
                  {#if confirmId === p.id}
                    <span class="inline end">
                      <span class="label">{t('places.delete_ask')}</span>
                      <button class="btn btn--sm danger" type="button" disabled={busyId !== null} onclick={() => remove(p)}>
                        {#if busyId === p.id}<LoaderCircle size={14} class="spinner" aria-hidden="true" />{/if}{t('places.delete')}
                      </button>
                      <button class="btn btn--sm" type="button" onclick={() => (confirmId = null)}>{t('places.cancel')}</button>
                    </span>
                  {:else}
                    <span class="inline end">
                      <button class="icon" type="button" aria-label={t('places.teleport')} title={t('places.teleport')} onclick={() => teleport(p)}><Navigation size={15} aria-hidden="true" /></button>
                      <button class="icon" type="button" aria-label={t('places.move')} title={t('places.move')} onclick={() => move(p)}><Move size={15} aria-hidden="true" /></button>
                      {#if kind === 'fights'}
                        <button class="icon" type="button" aria-label={t('places.rename')} title={t('places.rename')} onclick={() => { renameId = p.id; renameText = p.name ?? '' }}><Pencil size={15} aria-hidden="true" /></button>
                      {:else}
                        <button class="icon" type="button" aria-label={t('places.respawn')} title={t(kind === 'spawns' ? 'places.respawn_spawn' : 'places.respawn_prop')} disabled={busyId !== null} onclick={() => respawn(p)}>
                          {#if busyId === p.id}<LoaderCircle size={15} class="spinner" aria-hidden="true" />{:else}<RotateCcw size={15} aria-hidden="true" />{/if}
                        </button>
                      {/if}
                      <button class="icon icon--danger" type="button" aria-label={t('places.delete')} title={t('places.delete')} onclick={() => (confirmId = p.id)}><Trash2 size={15} aria-hidden="true" /></button>
                    </span>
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
    {:else if busyId === null && !loading && places.length > 0}
      <p class="label">{t('places.sorted')}</p>
    {/if}
  </section>
</div>

<style>
  .loc { display: flex; flex-direction: column; gap: 12px; height: 100%; }

  .kinds { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 8px; flex-shrink: 0; }
  .kind {
    display: flex; align-items: center; gap: 8px;
    padding: 10px 12px;
    background: var(--surface-raised); border: 1px solid var(--border);
    color: var(--text-secondary); font-size: 14px; font-weight: 600; text-align: left;
    transition: border-color var(--dur) var(--ease), color var(--dur) var(--ease), background var(--dur) var(--ease);
  }
  .kind:hover { color: var(--text-primary); border-color: var(--green-border); }
  .kind:focus-visible { outline: none; box-shadow: var(--focus); }
  .kind--active { color: var(--text-primary); border-color: var(--green); background: var(--green-tint); }
  .kind__count { margin-left: auto; font-size: 13px; color: var(--text-secondary); }
  .kind--active .kind__count { color: var(--text-primary); }

  .list { flex: 1 1 auto; min-height: 0; }
  .bar { display: flex; align-items: center; gap: 12px; }
  .grow { flex: 1 1 auto; min-width: 0; }

  .toggle { display: flex; align-items: center; gap: 10px; padding: 5px 10px; background: var(--surface); border: 1px solid var(--border); font-size: 13px; font-weight: 600; cursor: pointer; white-space: nowrap; }
  .toggle:hover { border-color: var(--green-border); }

  .add { display: flex; align-items: flex-end; gap: 10px; padding: 10px 12px; background: var(--surface); border: 1px solid var(--border); }
  .field { display: flex; flex-direction: column; gap: 6px; }
  .hint { max-width: 230px; padding-bottom: 8px; }
  .sans { font-family: var(--font-sans); }
  .rename { width: 280px; }

  .scroll { min-height: 0; flex: 1 1 auto; overflow-y: auto; margin: 0 -16px; }
  .ltable { width: 100%; border-collapse: collapse; font-size: 14px; }
  .ltable th { position: sticky; top: 0; z-index: 1; text-align: left; font-size: 12px; font-weight: 600; color: var(--text-secondary); padding: 8px 10px; border-bottom: 1px solid var(--border); background: var(--surface); }
  .ltable td { padding: 5px 10px; border-bottom: 1px solid var(--border); vertical-align: middle; height: 42px; }
  .ltable tr:last-child td { border-bottom: 0; }
  .ltable th:first-child, .ltable td:first-child { padding-left: 16px; }
  .ltable th:last-child, .ltable td:last-child { padding-right: 16px; }
  .ltable .r { text-align: right; }
  .id { width: 56px; color: var(--text-secondary); font-size: 12px; }
  .what { width: 100%; max-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .dist { white-space: nowrap; font-size: 13px; color: var(--text-secondary); }
  .muted { color: var(--text-secondary); }
  .act { white-space: nowrap; }
  .inline { display: inline-flex; align-items: center; gap: 8px; max-width: 100%; }
  .inline.end { justify-content: flex-end; width: 100%; }

  .icon {
    width: 30px; height: 30px; display: grid; place-items: center;
    background: var(--surface); border: 1px solid var(--border); color: var(--text-secondary);
    transition: color var(--dur) var(--ease), border-color var(--dur) var(--ease);
  }
  .icon:hover:enabled { color: var(--text-primary); border-color: var(--green); }
  .icon:focus-visible { outline: none; box-shadow: var(--focus); }
  .icon:disabled { opacity: 0.4; cursor: not-allowed; }
  .icon--danger:hover:enabled { color: var(--red-ink); border-color: var(--red-border); }
  .danger { border-color: var(--red-border); color: var(--red-ink); }

</style>
