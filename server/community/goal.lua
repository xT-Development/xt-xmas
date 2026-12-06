-- The city goal: progress from pickups and tree searches, admin edits, and the snowball fight it unlocks
local config = require 'configs.server'
local db = require 'server.core.db'
local season = require 'server.core.season'
local places = require 'server.world.places'
local event = require 'server.community.event'

local settings = config.goal or {}

local defaultTarget = math.tointeger(settings.target)
if not defaultTarget or defaultTarget < 1 then
    lib.print.warn('goal.target must be a whole number above 0; using 5000')
    defaultTarget = 5000
end

local weights = {}
for key, weight in pairs(settings.weights or {}) do
    local n = math.tointeger(weight)

    if n and n >= 0 then
        weights[key] = n
    else
        lib.print.warn(('goal.weights.%s must be a whole number of 0 or more; skipped'):format(key))
    end
end

local state = { season = season.id(), progress = 0, unlocked = false, target = defaultTarget }

local function key(name, id)
    return ('goal_%s_%d'):format(name, id)
end

local function loadGoal()
    local id = season.id()
    local row = db.getGoal(id)
    local stored = db.getWorld()

    state = {
        season = id,
        progress = row and row.progress or 0,
        unlocked = row ~= nil and row.unlocked_at ~= nil,
        target = math.tointeger(tonumber(stored[key('target', id)])) or defaultTarget,
        spot = math.tointeger(tonumber(stored[key('spot', id)])),
    }
end

local function spot()
    return state.spot and places.get('fights', state.spot) or places.list('fights')[1]
end

local function unlock(id)
    state.unlocked = true
    if not db.unlockGoal(id, state.target) then return end

    TriggerClientEvent('xt-xmas:client:notify', -1, { key = 'notify.goal_unlocked', type = 'success', duration = 10000 })

    local where = spot()
    if where then
        event.start(where)
    else
        lib.print.warn('the city goal was reached, but there is no snowball fight spot to hold it at; add one on /xmasadmin')
    end
end

db.ready(loadGoal)

season.onNewDay(function(_, newSeason)
    if newSeason then CreateThread(loadGoal) end
end)

local goal = {}

---@param key 'collect' | 'tree'
function goal.add(key)
    local amount = weights[key]
    if not amount or amount < 1 then return end

    local id = state.season
    db.addGoal(id, amount)

    if id ~= state.season then return end

    state.progress += amount
    if state.unlocked or state.progress < state.target then return end

    unlock(id)
end

---@return { collect: integer, tree: integer }
function goal.weights()
    return { collect = weights.collect or 0, tree = weights.tree or 0 }
end

---@type fun(): { id: integer, name: string, coords: vector3 }?
goal.spot = spot

---@return { progress: integer, target: integer, unlocked: boolean, where: string?, spot: integer? }
function goal.get()
    local where = spot()
    return { progress = state.progress, target = state.target, unlocked = state.unlocked, where = where and where.name, spot = where and where.id }
end

---@param changes { progress: integer?, target: integer?, spot: integer? }
---@return { progress: integer, target: integer, unlocked: boolean, where: string?, spot: integer? }
function goal.set(changes)
    local id = state.season

    if changes.target then
        db.setWorld(key('target', id), tostring(changes.target))
        state.target = changes.target
    end

    if changes.spot then
        db.setWorld(key('spot', id), tostring(changes.spot))
        state.spot = changes.spot
    end

    if changes.progress then
        db.setGoal(id, changes.progress)
        state.progress = changes.progress
    end

    if state.progress >= state.target then
        if not state.unlocked then unlock(id) end
    elseif state.unlocked then
        db.relockGoal(id)
        state.unlocked = false
    end

    return goal.get()
end

return goal
