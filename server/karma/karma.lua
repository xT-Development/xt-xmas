-- Holiday karma: the tiers, clamped changes and the notice a player gets when their karma moves.
local shared = require 'configs.shared'
local players = require 'server.core.players'

local bounds = players.bounds

local tiers = {}
for id, min in pairs(shared.karma.tiers) do
    if type(min) == 'number' then
        tiers[#tiers + 1] = { id = id, min = min }
    else
        lib.print.warn(('karma.tiers.%s must be a number; skipped'):format(id))
    end
end

table.sort(tiers, function(a, b) return a.min < b.min end)

local ranks = {}
for i = 1, #tiers do
    ranks[tiers[i].id] = i
end

local karma = {}

---@return { id: string, min: number }[]
function karma.tiers()
    return tiers
end

---@param value integer
---@return string?
function karma.tierOf(value)
    local tier = tiers[1] and tiers[1].id

    for i = 2, #tiers do
        if value < tiers[i].min then break end
        tier = tiers[i].id
    end

    return tier
end

---@param tier string?
---@return integer
function karma.rank(tier)
    return tier and ranks[tier] or 0
end

---@param src number?
---@return integer?
function karma.get(src)
    local player = players.get(src)
    return player and player.karma
end

---@param src number?
---@param value integer
---@param reason? string
---@return integer?
---@return integer?
function karma.set(src, value, reason)
    local player = players.get(src)
    if not player then return end

    local new = math.clamp(value, bounds.min, bounds.max)
    local delta = new - player.karma

    players.setKarma(player, new)
    lib.print.debug(('karma of %s set to %s (%s)'):format(src, new, reason or 'no reason'))

    return new, delta
end

---@param src number?
---@param amount integer
---@param reason? string
---@return integer?
function karma.add(src, amount, reason)
    local player = players.get(src)
    if not player then return end

    local new, delta = karma.set(src, player.karma + amount, reason)
    if delta == 0 then return new end

    TriggerClientEvent('xt-xmas:client:notify', src, {
        key = delta > 0 and 'notify.karma_up' or 'notify.karma_down',
        args = { math.abs(delta), new },
        type = delta > 0 and 'success' or 'warning',
    })

    return new
end

return karma
