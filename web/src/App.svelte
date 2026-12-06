<script lang="ts">
  // Santa's Workshop and the admin page: Lua message wiring, the one close path (button and ESC), tabs and their states.
  import { onMount, type Component } from 'svelte'
  import { CalendarDays, Flag, Gift, MapPin, TreePine, Users } from '@lucide/svelte'
  import { isEnvBrowser } from './lib/debug'
  import { mockOpen } from './lib/mock'
  import { onNuiMessage, unhandled } from './lib/nui'
  import { app, close, hide, loadAdmin, loadWorkshop, openAdmin, openWorkshop, t } from './lib/store.svelte'
  import type { AdminTab, Tab } from './lib/types'
  import Advent from './components/Advent.svelte'
  import AdminGoal from './components/AdminGoal.svelte'
  import AdminLocations from './components/AdminLocations.svelte'
  import AdminPlayers from './components/AdminPlayers.svelte'
  import Overview from './components/Overview.svelte'
  import Rewards from './components/Rewards.svelte'
  import Status from './components/Status.svelte'

  type TabDef = { id: Tab; icon: Component<{ size?: number }> }

  const WORKSHOP: TabDef[] = [
    { id: 'overview', icon: TreePine },
    { id: 'rewards', icon: Gift },
    { id: 'advent', icon: CalendarDays },
  ]

  const ADMIN: TabDef[] = [
    { id: 'players', icon: Users },
    { id: 'goal', icon: Flag },
    { id: 'locations', icon: MapPin },
  ]

  const tabs = $derived(app.view === 'admin' ? ADMIN : WORKSHOP)

  function pick(id: Tab) {
    app.tab = id
    if (app.view === 'admin') app.adminTab = id as AdminTab
  }

  function onKey(e: KeyboardEvent) {
    if (e.key !== 'Escape' || !app.open) return
    e.preventDefault()
    close()
  }

  onMount(() => {
    const off = onNuiMessage((msg) => {
      switch (msg.action) {
        case 'openWorkshop':
          openWorkshop(msg.data)
          break
        case 'openAdmin':
          openAdmin(msg.data)
          break
        case 'closeWorkshop':
          hide()
          break
        default:
          unhandled(msg)
      }
    })

    if (isEnvBrowser()) {
      document.documentElement.classList.add('dev')
      const query = new URLSearchParams(window.location.search)
      const tab = query.get('tab')
      if (query.get('view') === 'admin') openAdmin(mockOpen(tab))
      else {
        openWorkshop(mockOpen(tab))
        if (WORKSHOP.some((x) => x.id === tab)) app.tab = tab as Tab
      }
    }

    return off
  })
</script>

<svelte:window onkeydown={onKey} />

{#if app.open}
  <div class="overlay">
    <div class="panel" role="dialog" aria-modal="true" aria-labelledby="xmas-title">
      <header class="panel__header">
        <h1 id="xmas-title" class="panel__title display">{t(app.view === 'admin' ? 'ui.admin.title' : 'ui.title')}</h1>
        <button class="panel__close" type="button" aria-label={t('ui.close')} onclick={close}>ESC</button>
      </header>
      <div class="candy" aria-hidden="true"></div>

      <div class="tabs" role="tablist">
        {#each tabs as tab (tab.id)}
          <button class="tab" class:tab--active={app.tab === tab.id} type="button" role="tab" aria-selected={app.tab === tab.id} onclick={() => pick(tab.id)}>
            <tab.icon size={16} />{t(`ui.tab.${tab.id}`)}
          </button>
        {/each}
      </div>

      <div class="panel__body" role="tabpanel">
        {#if app.view === 'admin'}
          {#if !app.admin}
            <Status loading={app.loading} error={app.error} onretry={loadAdmin} />
          {:else if app.tab === 'goal'}
            <AdminGoal admin={app.admin} />
          {:else if app.tab === 'locations'}
            <AdminLocations admin={app.admin} />
          {:else}
            <AdminPlayers admin={app.admin} />
          {/if}
        {:else if !app.workshop}
          <Status loading={app.loading} error={app.error} onretry={() => loadWorkshop()} />
        {:else if app.tab === 'rewards'}
          <Rewards w={app.workshop} />
        {:else if app.tab === 'advent'}
          <Advent w={app.workshop} />
        {:else}
          <Overview w={app.workshop} />
        {/if}
      </div>
    </div>
  </div>
{/if}
