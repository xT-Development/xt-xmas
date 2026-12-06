-- The Workshop shop: validated rewards, what a character has bought, and redeeming one.
local config = require 'configs.server'
local shared = require 'configs.shared'
local db = require 'server.core.db'
local players = require 'server.core.players'
local guard = require 'server.core.guard'
local karma = require 'server.karma.karma'
local give = require 'server.workshop.give'

local list, byId = {}, {}

local function costOf(cost, key)
    if type(cost) ~= 'table' or not next(cost) then
        lib.print.warn(('%s.cost needs at least one balance; skipped'):format(key))
        return
    end

    local copy = {}
    for item, amount in pairs(cost) do
        local n = math.tointeger(amount)

        if not shared.items[item] or not n or n < 1 then
            lib.print.warn(('%s.cost.%s must be a known balance and a whole number above 0; skipped'):format(key, item))
            return
        end

        copy[item] = n
    end

    return copy
end

local configured = config.rewards or {}
for i = 1, #configured do
    local reward = configured[i]
    local key = ('rewards[%d]'):format(i)
    local id = type(reward) == 'table' and reward.id
    local limit = id and math.tointeger(reward.limit)
    local cost

    if type(id) ~= 'string' or #id > 32 or byId[id] then
        lib.print.warn(('%s.id must be a unique string of up to 32 characters; skipped'):format(key))
    elseif not limit or limit < 1 or limit > 65535 then
        lib.print.warn(('%s.limit must be a whole number from 1 to 65535; skipped'):format(key))
    elseif reward.minTier ~= nil and karma.rank(reward.minTier) == 0 then
        lib.print.warn(('%s.minTier names no karma tier; skipped'):format(key))
    elseif give.check(reward.give, ('%s.give'):format(key)) then
        cost = costOf(reward.cost, key)
    end

    if cost then
        local entry = {
            id = id,
            give = reward.give,
            prize = give.prize(reward.give),
            cost = cost,
            limit = limit,
            minTier = reward.minTier,
        }

        list[#list + 1] = entry
        byId[id] = entry
    end
end

local function locked(player, reward)
    return reward.minTier ~= nil and karma.rank(karma.tierOf(player.karma)) < karma.rank(reward.minTier)
end

local function refund(src, player, reward)
    local refunded = db.refund(player.season, player.charId, reward.id, reward.cost)

    if refunded then
        lib.print.error(('reward %s for player %s was not paid; the cost was refunded'):format(reward.id, src))
    else
        lib.print.error(('reward %s for player %s (%s) was not paid and the refund failed'):format(
            reward.id,
            src,
            player.charId
        ))
    end

    return refunded
end

local rewards = {}

---@param player table
---@return table[]
function rewards.list(player)
    local bought = {}
    local rows = db.getPurchases(player.season, player.charId)

    for i = 1, #rows do
        bought[rows[i].reward_id] = rows[i].count
    end

    local out = {}
    for i = 1, #list do
        local reward = list[i]

        out[i] = {
            id = reward.id,
            label = locale(('reward.%s'):format(reward.id)),
            prize = reward.prize,
            cost = reward.cost,
            limit = reward.limit,
            bought = bought[reward.id] or 0,
            minTier = reward.minTier,
            locked = locked(player, reward),
        }
    end

    return out
end

---@param src number
---@param player table
---@param rewardId string
---@return table
function rewards.redeem(src, player, rewardId)
    local reward = byId[rewardId]
    if not reward then
        return guard.refuse(src, 'redeem', 'error.unknown_reward')
    end

    if locked(player, reward) then
        return { success = false, error = 'error.tier_locked' }
    end

    if reward.give.kind == 'karma' and player.karma >= players.bounds.max then
        return { success = false, error = 'error.limit_reached' }
    end

    for item, amount in pairs(reward.cost) do
        if (player.balances[item] or 0) < amount then
            return { success = false, error = 'error.not_enough' }
        end
    end

    if not give.canCarry(src, reward.give) then
        return { success = false, error = 'error.cannot_carry' }
    end

    local bought, failure = db.redeem(player.season, player.charId, reward.id, reward.cost, reward.limit)
    if not bought then
        return { success = false, error = failure }
    end

    if players.get(src) ~= player then
        refund(src, player, reward)
        return { success = false, error = 'error.failed' }
    end

    players.adjust(player, reward.cost, -1)

    if not give.pay(src, player, reward.give, ('xt-xmas reward %s'):format(reward.id)) then
        if refund(src, player, reward) then players.adjust(player, reward.cost, 1) end
        return { success = false, error = 'error.failed' }
    end

    lib.print.debug(('player %s redeemed %s (%d of %d)'):format(src, reward.id, bought, reward.limit))

    return { success = true, balances = players.balances(player), reward = { id = reward.id, bought = bought } }
end

return rewards
