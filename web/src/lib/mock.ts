// Browser-mode fake server: one handler per NUI action so pnpm dev renders every tab with no game (?mock=full|empty|one|max|error).
import enLocales from '../../../locales/en.json'
import type { AdminPlayer, AdminState, Balances, Door, Kind, OpenPayload, Place, Prize, Reward, Tier, Workshop } from './types'

const LATENCY = 250

function flatten(source: unknown, prefix = '', out: Record<string, string> = {}) {
  for (const [key, value] of Object.entries(source as Record<string, unknown>)) {
    const path = prefix ? `${prefix}.${key}` : key
    if (value && typeof value === 'object') flatten(value, path, out)
    else out[path] = String(value)
  }
  return out
}

export const mockLocales = flatten(enLocales)

const scenario = new URLSearchParams(window.location.search).get('mock') ?? 'full'

const TIERS: Tier[] = [
  { id: 'krampus', min: 0 },
  { id: 'naughty', min: 20 },
  { id: 'nice', min: 50 },
  { id: 'favourite', min: 85 },
]

const tierOf = (karma: number) => [...TIERS].reverse().find((t) => karma >= t.min)!.id
const rank = (tier?: string) => TIERS.findIndex((t) => t.id === tier)

const item = (name: string, label: string, count: number): Prize => ({ kind: 'item', name, label, count })
const money = (count: number): Prize => ({ kind: 'money', label: 'prize.money', count })
const karma = (count: number): Prize => ({ kind: 'karma', label: 'prize.karma', count })
const balance = (name: string, count: number): Prize => ({ kind: 'balance', name, label: `collectible.${name}`, count })

const REWARDS: Omit<Reward, 'label' | 'locked'>[] = [
  { id: 'snowballs', prize: item('WEAPON_SNOWBALL', 'Snowball', 10), cost: { candy_cane: 5 }, limit: 10, bought: 3 },
  { id: 'candycane', prize: item('WEAPON_CANDYCANE', 'Candy Cane', 1), cost: { candy_cane: 25 }, limit: 1, bought: 0 },
  { id: 'pocket_money', prize: money(500), cost: { gingerbread: 6 }, limit: 5, bought: 1 },
  { id: 'good_deed', prize: karma(5), cost: { candy_cane: 15 }, limit: 3, bought: 0 },
  { id: 'santas_bonus', prize: money(2500), cost: { candy_cane: 30, ornament: 5 }, limit: 1, bought: 0, minTier: 'nice' },
  { id: 'launcher', prize: item('WEAPON_SNOWLAUNCHER', 'Snowball Launcher', 1), cost: { candy_cane: 40, ornament: 10 }, limit: 1, bought: 0, minTier: 'favourite' },
  { id: 'repent', prize: karma(5), cost: { coal: 3 }, limit: 3, bought: 0 },
]

const DOOR_PRIZES: Prize[] = [money(250), item('WEAPON_SNOWBALL', 'Snowball', 5), balance('candy_cane', 5), karma(2)]

const doorPrize = (n: number): Prize => (n === 24 ? item('WEAPON_CANDYCANE', 'Candy Cane', 1) : DOOR_PRIZES[(n - 1) % 4])

const NAMES = [
  'Marcus Hale', 'Jenna Ortiz', 'Dex Moreno', 'Ivy Calder',
  'Maximilian Featherstonehaugh-Worthington', 'Theo Banks', 'Rosa Lind', 'Kai Mercer',
]

const LONGEST = 'Bartholomew Montgomery-Fitzwilliam Featherstonehaugh-Worthington'

function nextReset(): number {
  const at = new Date()
  if (at.getHours() >= 6) at.setDate(at.getDate() + 1)
  at.setHours(6, 0, 0, 0)
  return Math.floor(at.getTime() / 1000)
}

function doors(today: number, claimed: number[]): Door[] {
  return Array.from({ length: 24 }, (_, i) => {
    const n = i + 1
    if (claimed.includes(n)) return { door: n, state: 'claimed', prize: doorPrize(n) }
    if (n === today) return { door: n, state: 'open' }
    if (n < today) return { door: n, state: 'catchup' }
    return { door: n, state: 'locked' }
  })
}

function seed(): { me: { karma: number; balances: Balances }; workshop: Workshop; admin: AdminState } {
  const max = scenario === 'max'
  const one = scenario === 'one'
  const empty = scenario === 'empty'

  const karmaNow = max ? 100 : one ? 12 : empty ? 50 : 68
  const balances: Balances = empty ? ([] as unknown as Balances) : max
    ? { candy_cane: 9999, gingerbread: 9999, ornament: 9999, coal: 9999 }
    : one ? { candy_cane: 1 } : { candy_cane: 14, gingerbread: 6, ornament: 3, coal: 2 }

  const rewards = (empty ? [] : one ? REWARDS.slice(0, 1) : REWARDS).map((r) => ({
    ...r,
    cost: { ...r.cost },
    bought: max ? r.limit : r.bought,
  }))

  const today = max ? 24 : one ? 1 : empty ? 0 : 9
  const advent = empty ? doors(today, []) : max
    ? doors(today, Array.from({ length: 24 }, (_, i) => i + 1))
    : one ? doors(today, []) : doors(today, [1, 2, 5])

  const names = max ? [LONGEST, ...NAMES] : one ? [NAMES[0]] : empty ? [] : NAMES
  const players: AdminPlayer[] = names.map((name, i) => {
    const k = max ? 100 : [81, 92, 34, 68, 12, 50, 0, 100][i % 8]
    return { id: [3, 7, 12, 15, 21, 24, 31, 48, 1024][i], name, karma: k, tier: tierOf(k) }
  })

  const goal = {
    progress: max ? 5000 : empty ? 0 : one ? 1 : 3412,
    target: 5000,
    unlocked: max,
    where: 'Legion Square',
    spot: 1,
  }
  const spots = [{ id: 1, name: 'Legion Square' }, { id: 2, name: 'Vespucci Beach' }]

  const workshop: Workshop = {
    karma: karmaNow,
    max: 100,
    tier: tierOf(karmaNow),
    tiers: TIERS,
    balances,
    today: { found: max ? 20 : empty ? 0 : one ? 1 : 5, total: 20, resetsAt: nextReset() },
    rewards: [],
    advent: { today, doors: advent },
    goal,
    board: empty
      ? { top: [], me: { hits: 0 } }
      : {
          top: [
            { name: 'Holly Winters', hits: 42 },
            { name: 'Nick Frost', hits: 31 },
            { name: 'Ivy Bell', hits: 18 },
          ],
          me: { rank: 3, hits: 18 },
        },
  }

  return {
    me: { karma: karmaNow, balances },
    workshop: { ...workshop, rewards: rewards.map((r) => ({ ...r, label: mockLocales[`reward.${r.id}`] ?? r.id, locked: false })) },
    admin: {
      players,
      world: { decor: !one },
      goal,
      spots,
      counts: { spawns: 0, trees: 0, decor: 0, fights: 0 },
      event: max ? { name: 'Legion Square', secondsLeft: 600 } : undefined,
      eventSettings: { minutes: 15, radius: 60, snowballs: 10 },
      karmaMax: 100,
      goalWeights: { collect: 1, tree: 1 },
    } as AdminState,
  }
}

const db = seed()

function snapshot(): Workshop {
  const w = db.workshop
  w.karma = db.me.karma
  w.tier = tierOf(db.me.karma)
  w.balances = db.me.balances
  for (const r of w.rewards) r.locked = !!r.minTier && rank(w.tier) < rank(r.minTier)
  return w
}

function grant(prize: Prize) {
  if (prize.kind === 'karma') db.me.karma = Math.min(100, db.me.karma + prize.count)
  if (prize.kind === 'balance' && prize.name) db.me.balances[prize.name] = (db.me.balances[prize.name] ?? 0) + prize.count
}

function redeem(id: unknown) {
  const reward = snapshot().rewards.find((r) => r.id === id)
  if (!reward) return { success: false, error: 'error.unknown_reward' }
  if (reward.locked) return { success: false, error: 'error.tier_locked' }
  if (reward.bought >= reward.limit) return { success: false, error: 'error.limit_reached' }
  if (Object.entries(reward.cost).some(([k, n]) => (db.me.balances[k] ?? 0) < n)) return { success: false, error: 'error.not_enough' }

  for (const [k, n] of Object.entries(reward.cost)) db.me.balances[k] -= n
  reward.bought += 1
  grant(reward.prize)
  return { success: true, balances: db.me.balances, reward: { id: reward.id, bought: reward.bought } }
}

function openDoor(n: unknown) {
  const door = db.workshop.advent.doors.find((d) => d.door === n)
  if (!door) return { success: false, error: 'error.invalid_request' }
  if (door.state === 'locked') return { success: false, error: 'error.door_locked' }
  if (door.state === 'missed') return { success: false, error: 'error.door_missed' }
  if (door.state === 'claimed') return { success: false, error: 'error.already_claimed' }
  if (n === 7) return { success: false, error: 'error.cannot_carry' }

  door.state = 'claimed'
  door.prize = doorPrize(door.door)
  grant(door.prize)
  db.me.karma = Math.min(100, db.me.karma + 1)
  return { success: true, door: { door: door.door, state: 'claimed', reward: door.prize } }
}

function setKarma(data: { target?: unknown; karma?: unknown } | undefined) {
  const player = db.admin.players.find((p) => p.id === data?.target)
  const value = Number(data?.karma)
  if (!player || !Number.isInteger(value)) return { success: false, error: 'error.invalid_request' }
  player.karma = Math.max(0, Math.min(100, value))
  player.tier = tierOf(player.karma)
  return { success: true, player }
}

function setWorld(data: { decor?: unknown } | undefined) {
  if (typeof data?.decor === 'boolean') db.admin.world.decor = data.decor
  return { success: true, world: db.admin.world }
}

function setGoal(data: { progress?: unknown; target?: unknown; spot?: unknown } | undefined) {
  const goal = db.admin.goal
  const spot = db.admin.spots.find((s) => s.id === data?.spot)
  if (data?.spot !== undefined && !spot) return { success: false, error: 'error.place_missing' }
  if (typeof data?.progress === 'number') goal.progress = data.progress
  if (typeof data?.target === 'number') goal.target = data.target
  if (spot) Object.assign(goal, { spot: spot.id, where: spot.name })
  goal.unlocked = goal.progress >= goal.target
  return { success: true, goal, event: db.admin.event }
}

function setEvent(on: boolean) {
  if (on === Boolean(db.admin.event)) return { success: false, error: on ? 'error.event_running' : 'error.event_off' }
  db.admin.event = on ? { name: db.admin.goal.where ?? '', secondsLeft: 900 } : undefined
  return on ? { success: true, event: db.admin.event } : { success: true }
}

const at = (x: number, y: number, z: number, w?: number) => ({ x, y, z, w })
const ITEMS = ['candy_cane', 'gingerbread', 'ornament']

const PLACES: Record<Kind, Place[]> = {
  spawns: Array.from({ length: scenario === 'empty' ? 0 : 24 }, (_, i) => ({
    id: i + 1, coords: at(195 + i * 9, -933 - i * 4, 30.7), distance: 12 + i * 37, item: i % 3 === 0 ? ITEMS[i % 9 / 3] : undefined,
  })),
  trees: [{ id: 1, model: 'prop_xmas_tree_int', coords: at(197.7, -930.8, 30.7, 190), distance: 6 }, { id: 3, model: 'prop_snow_tree_04_d', coords: at(240, -880, 30.5, 0), distance: 64 }],
  decor: [{ id: 1, model: 'prop_xmas_ext', coords: at(188.6, -944.3, 29.7, 0), distance: 18 }],
  fights: [{ id: 1, name: 'Legion Square', coords: at(195.2, -933.8, 30.7), distance: 4 }, { id: 2, name: 'Vespucci Beach', coords: at(-1380, -1450, 4.4), distance: 2210 }],
}

for (const kind of Object.keys(PLACES) as Kind[]) db.admin.counts[kind] = PLACES[kind].length

const MODELS: Partial<Record<Kind, string[]>> = {
  trees: ['prop_xmas_tree_int', 'prop_xmas_ext', 'prop_snow_tree_04_d', 'prop_snow_tree_03_e'],
  decor: ['prop_xmas_ext', 'prop_xmas_tree_int', 'xm3_prop_xm3_snowman_01a', 'xm3_prop_xm3_present_01a'],
}

function placeIn(data: { kind?: unknown; id?: unknown } | undefined) {
  const entries = PLACES[data?.kind as Kind]
  return entries ? { entries, place: entries.find((p) => p.id === data?.id) } : null
}

function renamePlace(data: { kind?: unknown; id?: unknown; name?: unknown } | undefined) {
  const found = placeIn(data)
  const name = typeof data?.name === 'string' ? data.name.trim() : ''
  if (!found?.place || data?.kind !== 'fights' || !name || name.length > 48) return { success: false, error: 'error.invalid_request' }
  found.place.name = name
  return { success: true, place: found.place }
}

function deletePlace(data: { kind?: unknown; id?: unknown } | undefined) {
  const found = placeIn(data)
  if (!found?.place) return { success: false, error: 'error.place_missing' }
  found.entries.splice(found.entries.indexOf(found.place), 1)
  return { success: true }
}

let lastWorkshop = 0

function workshop() {
  const now = Date.now()
  if (now - lastWorkshop < 1000) return { success: false, error: 'error.too_fast' }
  lastWorkshop = now
  return { success: true, workshop: snapshot() }
}

function call(name: unknown, args: any): unknown {
  if (scenario === 'error') return { success: false, error: name === 'getWorkshop' ? 'error.not_loaded' : 'error.access_denied' }

  switch (name) {
    case 'getWorkshop': return workshop()
    case 'redeem': return redeem(args)
    case 'openAdventDoor': return openDoor(args)
    case 'adminGetState': return { success: true, admin: db.admin }
    case 'adminSetKarma': return setKarma(args)
    case 'adminSetWorld': return setWorld(args)
    case 'adminSetGoal': return setGoal(args)
    case 'adminStartEvent': return setEvent(true)
    case 'adminStopEvent': return setEvent(false)
    case 'adminPlaces': return PLACES[args?.kind as Kind] ? { success: true, places: PLACES[args.kind as Kind], models: MODELS[args.kind as Kind] ?? [] } : { success: false, error: 'error.invalid_request' }
    case 'adminRenamePlace': return renamePlace(args)
    case 'adminDeletePlace': return deletePlace(args)
    case 'adminRespawnPlace': return placeIn(args)?.place && args.kind !== 'fights' ? { success: true, place: placeIn(args)!.place } : { success: false, error: 'error.invalid_request' }
    case 'placeTeleport':
    case 'placeMove':
    case 'placeAdd': return { success: true }
  }

  return { success: false, error: 'error.invalid_request' }
}

export function mockOpen(tab: string | null): OpenPayload {
  return { locales: mockLocales, tab: (tab ?? undefined) as OpenPayload['tab'] }
}

export function mockFetch(action: string, data: any): Promise<unknown> {
  const reply = action === 'close' ? { success: true } : action === 'rpc' ? call(data?.name, data?.args) : { success: false, error: 'error.invalid_request' }
  const wire = JSON.parse(JSON.stringify(reply))
  return new Promise((resolve) => setTimeout(() => resolve(wire), LATENCY))
}
