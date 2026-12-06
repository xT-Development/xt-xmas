// Shapes of every message and rpc payload passed between the Lua client and this page, plus the CEF globals it reads.
export type WorkshopTab = 'overview' | 'rewards' | 'advent'
export type AdminTab = 'players' | 'goal' | 'locations'
export type Tab = WorkshopTab | AdminTab

export type Kind = 'spawns' | 'trees' | 'decor' | 'fights'

export type Balances = Record<string, number>

export interface Prize {
  kind: 'item' | 'balance' | 'money' | 'karma'
  name?: string
  label: string
  count: number
}

export interface Tier {
  id: string
  min: number
}

export interface Reward {
  id: string
  label: string
  prize: Prize
  cost: Balances
  limit: number
  bought: number
  minTier?: string
  locked: boolean
}

export type DoorState = 'claimed' | 'open' | 'catchup' | 'locked' | 'missed'

export interface Door {
  door: number
  state: DoorState
  prize?: Prize
}

export interface Goal {
  progress: number
  target: number
  unlocked: boolean
  where?: string
  spot?: number
}

export interface Spot {
  id: number
  name: string
}

export interface LiveEvent {
  name: string
  secondsLeft: number
}

export interface Workshop {
  karma: number
  max: number
  tier: string
  tiers: Tier[]
  balances: Balances
  today: { found: number; total: number; resetsAt: number }
  rewards: Reward[]
  advent: { today: number; doors: Door[] }
  goal: Goal
  board: { top: { name: string; hits: number }[]; me: { rank?: number; hits: number } }
}

export interface World {
  decor: boolean
}

export interface AdminPlayer {
  id: number
  name: string
  karma: number
  tier: string
}

export interface AdminState {
  players: AdminPlayer[]
  world: World
  goal: Goal
  spots: Spot[]
  counts: Record<Kind, number>
  karmaMax: number
  goalWeights: { collect: number; tree: number }
  event?: LiveEvent
  eventSettings: { minutes: number; radius: number; snowballs: number }
}

export interface Place {
  id: number
  model?: string
  name?: string
  item?: string
  coords: { x: number; y: number; z: number; w?: number }
  distance: number
}

export interface OpenPayload {
  locales?: Record<string, string>
  tab?: Tab
  kind?: Kind
}

export type NuiMessage =
  | { action: 'openWorkshop'; data: OpenPayload }
  | { action: 'openAdmin'; data: OpenPayload }
  | { action: 'closeWorkshop'; data: Record<string, never> }

declare global {
  interface Window {
    invokeNative?: unknown
    GetParentResourceName?: () => string
  }
}

export type Result<T = object> = ({ success: true } & T) | { success: false; error?: string }

export interface RpcMap {
  getWorkshop: { args: undefined; res: { workshop: Workshop } }
  redeem: { args: string; res: { balances: Balances; reward: { id: string; bought: number } } }
  openAdventDoor: { args: number; res: { door: { door: number; state: 'claimed'; reward: Prize } } }
  adminGetState: { args: undefined; res: { admin: AdminState } }
  adminSetKarma: { args: { target: number; karma: number }; res: { player: AdminPlayer } }
  adminSetWorld: { args: Partial<World>; res: { world: World } }
  adminSetGoal: { args: { progress?: number; target?: number; spot?: number }; res: { goal: Goal; event?: LiveEvent } }
  adminStartEvent: { args: undefined; res: { event: LiveEvent } }
  adminStopEvent: { args: undefined; res: object }
  adminPlaces: { args: { kind: Kind }; res: { places: Place[]; models: string[] } }
  adminRenamePlace: { args: { kind: Kind; id: number; name: string }; res: { place: Place } }
  adminDeletePlace: { args: { kind: Kind; id: number }; res: object }
  adminRespawnPlace: { args: { kind: Kind; id: number }; res: { place: Place } }
  placeTeleport: { args: { x: number; y: number; z: number }; res: object }
  placeMove: { args: { kind: Kind; id: number; model?: string; heading?: number; label: string }; res: object }
  placeAdd: { args: { kind: Kind; model?: string; name?: string }; res: object }
}
