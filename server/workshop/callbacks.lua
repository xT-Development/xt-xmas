-- Santa's Workshop callbacks: the Workshop snapshot, redeeming a reward and opening an advent door.
local shared = require 'configs.shared'
local players = require 'server.core.players'
local guard = require 'server.core.guard'
local karma = require 'server.karma.karma'
local rewards = require 'server.workshop.rewards'
local advent = require 'server.workshop.advent'
local collectibles = require 'server.hunt.collectibles'
local goal = require 'server.community.goal'
local hits = require 'server.community.hits'

local function nearSanta(src)
    local locations = shared.santa.locations

    for i = 1, #locations do
        if guard.near(src, locations[i], 'workshop') then return true end
    end

    return false
end

players.callback('getWorkshop', 1000, function(_, player)
    return {
        success = true,
        workshop = {
            karma = player.karma,
            max = players.bounds.max,
            tier = karma.tierOf(player.karma),
            tiers = karma.tiers(),
            balances = players.balances(player),
            today = collectibles.today(player),
            rewards = rewards.list(player),
            advent = advent.state(player),
            goal = goal.get(),
            board = hits.board(player),
        },
    }
end)

players.callback('redeem', 1000, function(source, player, rewardId)
    if type(rewardId) ~= 'string' or #rewardId > 32 then
        return guard.refuse(source, 'redeem', 'error.invalid_request')
    end

    if not nearSanta(source) then
        return guard.refuse(source, 'redeem', 'error.too_far')
    end

    if not guard.lock(source) then
        return { success = false, error = 'error.too_fast' }
    end

    local result = rewards.redeem(source, player, rewardId)
    guard.unlock(source)

    return result
end)

players.callback('openAdventDoor', 1000, function(source, player, door)
    local n = math.tointeger(tonumber(door))
    if not n or n < 1 or n > 24 then
        return guard.refuse(source, 'openAdventDoor', 'error.invalid_request')
    end

    if not nearSanta(source) then
        return guard.refuse(source, 'openAdventDoor', 'error.too_far')
    end

    return advent.open(source, player, n)
end)
