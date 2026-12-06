// Shared page state (open flag, which page, dictionary, tab, the Workshop and admin payloads) and the text helpers.
import { fetchNui, rpc } from './nui'
import type { AdminState, AdminTab, Kind, OpenPayload, Prize, Tab, Workshop } from './types'

export const app = $state({
  open: false,
  view: 'workshop' as 'workshop' | 'admin',
  tab: 'overview' as Tab,
  adminTab: 'players' as AdminTab,
  kind: 'spawns' as Kind,
  admin: null as AdminState | null,
  locales: {} as Record<string, string>,
  workshop: null as Workshop | null,
  loading: false,
  error: '',
})

export type Arg = string | number | { mono: string }

const numbers = new Intl.NumberFormat()

export const num = (n: number): string => numbers.format(n)

export function t(key: string, ...args: (string | number)[]): string {
  const raw = app.locales[key]
  if (raw === undefined) return ''
  let i = 0
  return args.length ? raw.replace(/%s/g, () => String(args[i++] ?? '')) : raw
}

export const errorText = (key?: string): string => (key ? t(key) : '') || t('error.failed')

export function segments(key: string, args: Arg[]): { text: string; mono: boolean }[] {
  const pieces = (app.locales[key] ?? '').split('%s')
  const out: { text: string; mono: boolean }[] = []

  pieces.forEach((piece, i) => {
    if (piece) out.push({ text: piece, mono: false })
    if (i === pieces.length - 1) return
    const arg = args[i]
    if (typeof arg === 'number') out.push({ text: num(arg), mono: true })
    else if (typeof arg === 'object') out.push({ text: arg.mono, mono: true })
    else if (arg) out.push({ text: arg, mono: false })
  })

  return out
}

export const list = <T>(value: T[] | null | undefined): T[] => (Array.isArray(value) ? value : [])

export const have = (id: string): number => app.workshop?.balances?.[id] ?? 0

export const costOf = (cost: Record<string, number>): [string, number][] => Object.entries(cost ?? {})

export function prizeAmount(prize: Prize): string {
  if (prize.kind === 'money') return `$${num(prize.count)}`
  if (prize.kind === 'karma') return `+${num(prize.count)}`
  return `×${num(prize.count)}`
}

export const prizeLabel = (prize: Prize): string => t(prize.label) || prize.label

export function tierTone(tier?: string): string {
  if (tier === 'krampus' || tier === 'naughty') return 'badge--bad'
  if (tier === 'favourite') return 'badge--gold'
  return ''
}

let seq = 0

export async function loadWorkshop(quiet = false) {
  const id = ++seq
  if (!quiet) {
    app.loading = true
    app.error = ''
  }

  let res = await rpc('getWorkshop')
  if (quiet && id === seq && !res.success && res.error === 'error.too_fast') {
    await new Promise((resolve) => setTimeout(resolve, 1100))
    if (id !== seq) return
    res = await rpc('getWorkshop')
  }
  if (id !== seq) return

  app.loading = false
  if (res.success) {
    app.workshop = res.workshop
    app.error = ''
  } else if (!quiet) {
    app.error = res.error ?? 'error.failed'
  }
}

export function openWorkshop(data: OpenPayload) {
  app.locales = data.locales ?? {}
  app.view = 'workshop'
  app.tab = 'overview'
  app.workshop = null
  app.open = true
  loadWorkshop()
}

export async function loadAdmin() {
  app.loading = true
  app.error = ''
  const res = await rpc('adminGetState')
  app.loading = false
  if (res.success) app.admin = res.admin
  else app.error = res.error ?? 'error.failed'
}

const ADMIN_TABS: AdminTab[] = ['players', 'goal', 'locations']

export function openAdmin(data: OpenPayload) {
  app.locales = data.locales ?? {}
  if (ADMIN_TABS.includes(data.tab as AdminTab)) app.adminTab = data.tab as AdminTab
  if (data.kind) app.kind = data.kind
  app.view = 'admin'
  app.tab = app.adminTab
  app.admin = null
  app.open = true
  loadAdmin()
}

export function hide() {
  app.open = false
}

export function close() {
  if (!app.open) return
  app.open = false
  fetchNui('close').catch(() => {})
}
