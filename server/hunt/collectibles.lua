-- Daily pickups: which of today's spawns a character still has, and collecting one.
local places = require 'server.world.places'
local season = require 'server.core.season'
local players = require 'server.core.players'
local guard = require 'server.core.guard'
local goal = require 'server.community.goal'

local collectibles = {}

---@param player table
---@return { found: integer, total: integer, resetsAt: integer }
function collectibles.today(player)
    local list = season.list()
    local found = 0

    for i = 1, #list do
        if player.claims[('spawn:%d'):format(list[i][1])] then found += 1 end
    end

    return { found = found, total = #list, resetsAt = season.resetsAt() }
end

---@param player table
---@return table
function collectibles.spawns(player)
    local list = season.list()
    local spawns = {}

    for i = 1, #list do
        local id = list[i][1]

        local place = places.get('spawns', id)

        if place and not player.claims[('spawn:%d'):format(id)] then
            spawns[#spawns + 1] = { id = id, item = list[i][2], coords = place.coords }
        end
    end

    return { success = true, day = season.day(), spawns = spawns }
end

---@param src number
---@param player table
---@param id integer
---@return table
function collectibles.collect(src, player, id)
    local day, item, place = season.day(), season.item(id), places.get('spawns', id)
    if not item or not place then
        return { success = false, error = 'error.not_active' }
    end

    if not guard.near(src, place.coords, 'collect') then
        return guard.refuse(src, 'collect', 'error.too_far')
    end

    local key = ('spawn:%d'):format(id)
    if player.claims[key] or not players.claim(player, day, key) then
        return { success = false, error = 'error.already_collected' }
    end

    local balance = players.addBalance(player, item, 1)
    goal.add('collect')

    return { success = true, item = item, balance = balance, today = collectibles.today(player) }
end

return collectibles
