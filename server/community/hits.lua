-- Snowball hits: counts every time a player hits another player with a snowball, saves the totals and builds the Workshop leaderboard.
local db = require 'server.core.db'
local players = require 'server.core.players'
local guard = require 'server.core.guard'

local SNOWBALLS = { [`WEAPON_SNOWBALL`] = true, [`WEAPON_SNOWLAUNCHER`] = true }
local MAX_RANGE = 100.0
local SAVE_MS = 30000
local TOP = 3

local NetworkGetEntityFromNetworkId, IsPedAPlayer, GetPlayerPed, GetEntityCoords =
    NetworkGetEntityFromNetworkId, IsPedAPlayer, GetPlayerPed, GetEntityCoords

local dirty = {}

AddEventHandler('weaponDamageEvent', function(sender, data)
    if not SNOWBALLS[data.weaponType] then return end

    local src = math.tointeger(tonumber(sender))
    local player = src and players.get(src)
    if not player then return end

    local ids = data.hitGlobalIds
    local victim = NetworkGetEntityFromNetworkId(type(ids) == 'table' and ids[1] or data.hitGlobalId or 0)
    local ped = GetPlayerPed(src)

    if victim == 0 or victim == ped or not IsPedAPlayer(victim) then return end
    if #(GetEntityCoords(ped) - GetEntityCoords(victim)) > MAX_RANGE then return end

    if not guard.rate(src, 'snowballHit', 500) then return end

    player.hits += 1
    dirty[player] = true
end)

local function save()
    local list = {}
    for player in pairs(dirty) do
        list[#list + 1] = player
    end

    if #list == 0 then return end
    dirty = {}

    if not db.setHits(list) then
        lib.print.warn(('could not save the snowball hits of %d characters; trying again'):format(#list))

        for i = 1, #list do
            dirty[list[i]] = true
        end
    end
end

CreateThread(function()
    while true do
        Wait(SAVE_MS)
        save()
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource == cache.resource then save() end
end)

local hits = {}

---@param player table
---@return { top: { name: string, hits: integer }[], me: { hits: integer, rank: integer? } }
function hits.board(player)
    save()

    return {
        top = db.getTopHits(player.season, TOP),
        me = { hits = player.hits, rank = player.hits > 0 and db.getHitsRank(player.season, player.hits) or nil },
    }
end

return hits
