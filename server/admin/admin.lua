-- Admin operations behind the Admin tab: player karma, the decorations toggle, the city goal and the snowball fight
local config = require 'configs.server'
local db = require 'server.core.db'
local players = require 'server.core.players'
local karma = require 'server.karma.karma'
local goal = require 'server.community.goal'
local event = require 'server.community.event'
local places = require 'server.world.places'

local defaults = config.world or {}
local world = { decor = defaults.decor ~= false }

db.ready(function()
    local stored = db.getWorld()

    if stored.decor then world.decor = stored.decor == '1' end

    GlobalState:set('xt-xmas:world', world, true)
end)

local function row(src, player)
    return { id = src, name = player.name, karma = player.karma, tier = karma.tierOf(player.karma) }
end

local admin = {}

---@param src number
---@return boolean
function admin.allowed(src)
    local allowed = IsPlayerAceAllowed(src, config.adminAce)
    return allowed == true or allowed == 1
end

---@return table
function admin.getState()
    local list = {}
    for id, player in pairs(players.all()) do
        list[#list + 1] = row(id, player)
    end

    table.sort(list, function(a, b) return a.id < b.id end)

    local spots = {}
    for i, spot in ipairs(places.list('fights')) do
        spots[i] = { id = spot.id, name = spot.name }
    end

    local counts = {}
    for _, kind in ipairs({ 'spawns', 'trees', 'decor', 'fights' }) do
        counts[kind] = #places.list(kind)
    end

    return {
        success = true,
        admin = {
            players = list,
            world = world,
            goal = goal.get(),
            spots = spots,
            counts = counts,
            event = event.get(),
            eventSettings = event.settings(),
            karmaMax = players.bounds.max,
            goalWeights = goal.weights(),
        },
    }
end

---@param src number
---@param data { target: number, karma: integer }
---@return table
function admin.setKarma(src, data)
    local target = type(data) == 'table' and math.tointeger(tonumber(data.target))
    local value = target and math.tointeger(tonumber(data.karma))
    local player = value and players.get(target)

    if not player then
        return { success = false, error = 'error.invalid_request' }
    end

    local new = karma.set(target, value, ('admin %s'):format(src))
    lib.print.info(('admin %s set the karma of player %s (%s) to %s'):format(src, target, player.charId, new))

    return { success = true, player = row(target, player) }
end

---@param src number
---@param data { decor: boolean }
---@return table
function admin.setWorld(src, data)
    if type(data) ~= 'table' or type(data.decor) ~= 'boolean' then
        return { success = false, error = 'error.invalid_request' }
    end

    db.setWorld('decor', data.decor and '1' or '0')

    world = { decor = data.decor }
    GlobalState:set('xt-xmas:world', world, true)
    lib.print.info(('admin %s set decorations %s'):format(src, world.decor))

    return { success = true, world = world }
end

local GOAL_MAX = 100000000

local function count(value, min)
    local n = type(value) == 'number' and math.tointeger(value)
    return n and n >= min and n <= GOAL_MAX and n or nil
end

---@param src number
---@param data { progress: integer?, target: integer?, spot: integer? }
---@return table
function admin.setGoal(src, data)
    if type(data) ~= 'table' then
        return { success = false, error = 'error.invalid_request' }
    end

    local changes = {}

    if data.progress ~= nil then
        changes.progress = count(data.progress, 0)
        if not changes.progress then return { success = false, error = 'error.invalid_request' } end
    end

    if data.target ~= nil then
        changes.target = count(data.target, 1)
        if not changes.target then return { success = false, error = 'error.invalid_request' } end
    end

    if data.spot ~= nil then
        local id = type(data.spot) == 'number' and math.tointeger(data.spot)
        if not (id and places.get('fights', id)) then return { success = false, error = 'error.place_missing' } end
        changes.spot = id
    end

    if next(changes) == nil then
        return { success = false, error = 'error.invalid_request' }
    end

    local result = goal.set(changes)
    lib.print.info(('admin %s set the city goal to %s of %s, held at %s'):format(src, result.progress, result.target, result.where or 'nowhere'))

    return { success = true, goal = result, event = event.get() }
end

---@param src number
---@return table
function admin.startEvent(src)
    local spot = goal.spot()
    if not spot then
        return { success = false, error = 'error.no_spot' }
    end

    if not event.start(spot) then
        return { success = false, error = 'error.event_running' }
    end

    lib.print.info(('admin %s started the snowball fight at %s'):format(src, spot.name))
    return { success = true, event = event.get() }
end

---@param src number
---@return table
function admin.stopEvent(src)
    if not event.stop() then
        return { success = false, error = 'error.event_off' }
    end

    lib.print.info(('admin %s stopped the snowball fight'):format(src))
    return { success = true }
end

return admin
