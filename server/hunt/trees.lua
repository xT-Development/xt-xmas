-- Searchable trees: one search per tree per day, a gift rolled from the searcher's karma tier, coal for the naughty.
local config = require 'configs.server'
local season = require 'server.core.season'
local players = require 'server.core.players'
local guard = require 'server.core.guard'
local places = require 'server.world.places'
local karma = require 'server.karma.karma'
local give = require 'server.workshop.give'
local goal = require 'server.community.goal'

local ox_inventory = exports.ox_inventory

local function lootEntry(entry, key)
    local item = type(entry) == 'table' and type(entry.name) == 'string' and ox_inventory:Items(entry.name)
    if not item then
        lib.print.warn(('%s names no ox_inventory item; skipped'):format(key))
        return
    end

    if type(entry.chance) ~= 'number' or entry.chance <= 0 or entry.chance > 1 then
        lib.print.warn(('%s.chance must be above 0 and at most 1; skipped'):format(key))
        return
    end

    local min = math.tointeger(entry.amount or entry.min)
    local max = math.tointeger(entry.amount or entry.max)

    if not min or not max or min < 1 or max < min then
        lib.print.warn(('%s needs whole numbers with 1 <= min <= max; skipped'):format(key))
        return
    end

    return { name = entry.name, chance = entry.chance, min = min, max = max, weight = (item.weight or 0) * max }
end

local gifts = {}
for tier, gift in pairs(config.treeGifts or {}) do
    local key = ('treeGifts.%s'):format(tier)
    local coal = math.tointeger(gift.coal) or 0
    local maxLoot = math.tointeger(gift.maxLoot) or 0
    local loot = type(gift.loot) == 'table' and gift.loot or {}
    local entries = {}

    if karma.rank(tier) == 0 then lib.print.warn(('%s names no karma tier; it is never used'):format(key)) end

    for i = 1, #loot do
        entries[#entries + 1] = lootEntry(loot[i], ('%s.loot[%d]'):format(key, i))
    end

    if maxLoot < 1 then entries = {} end

    table.sort(entries, function(a, b) return a.chance < b.chance end)

    local worst = {}
    for i = 1, #entries do
        worst[i] = entries[i].weight
    end

    table.sort(worst, function(a, b) return a > b end)

    local weight = 0
    for i = 1, math.min(maxLoot, #worst) do
        weight += worst[i]
    end

    gifts[tier] = { coal = math.max(coal, 0), maxLoot = maxLoot, entries = entries, weight = weight }
end

local function roll(gift)
    local items = {}

    for i = 1, #gift.entries do
        local entry = gift.entries[i]

        if math.random() <= entry.chance then
            items[#items + 1] = { name = entry.name, count = math.random(entry.min, entry.max) }
            if #items >= gift.maxLoot then break end
        end
    end

    return items
end

local function hasRoom(src, gift)
    for i = 1, #gift.entries do
        local entry = gift.entries[i]
        if not ox_inventory:CanCarryItem(src, entry.name, entry.max) then return false end
    end

    return gift.weight == 0 or ox_inventory:CanCarryWeight(src, gift.weight) == true
end

local trees = {}

---@param src number
---@param player table
---@param id integer
---@return table
function trees.search(src, player, id)
    local tree = places.get('trees', id)
    if not tree then
        return guard.refuse(src, 'searchTree', 'error.invalid_request')
    end

    if not guard.near(src, tree.coords, 'tree') then
        return guard.refuse(src, 'searchTree', 'error.too_far')
    end

    local day, key = season.day(), ('tree:%d'):format(id)
    if player.claims[key] then
        return { success = false, error = 'error.already_searched' }
    end

    local tier = karma.tierOf(player.karma)
    local gift = gifts[tier] or { coal = 0, maxLoot = 0, entries = {}, weight = 0 }

    if not hasRoom(src, gift) then
        return { success = false, error = 'error.cannot_carry' }
    end

    local items = roll(gift)

    if not players.claim(player, day, key) then
        return { success = false, error = 'error.already_searched' }
    end

    if players.get(src) ~= player then
        players.unclaim(player, day, key)
        return { success = false, error = 'error.failed' }
    end

    local prizes = {}
    for i = 1, #items do
        local item = items[i]

        if ox_inventory:AddItem(src, item.name, item.count) then
            prizes[#prizes + 1] = give.prize({ kind = 'item', name = item.name, count = item.count })
        else
            lib.print.warn(('could not give %s x%d from tree %d to player %s'):format(item.name, item.count, id, src))
        end
    end

    if gift.coal > 0 then players.addBalance(player, 'coal', gift.coal) end

    goal.add('tree')

    return { success = true, tier = tier, items = prizes, coal = gift.coal }
end

return trees
