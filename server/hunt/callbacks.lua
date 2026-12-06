-- Hunt callbacks: today's pickups, collecting one and searching a tree.
local players = require 'server.core.players'
local guard = require 'server.core.guard'
local collectibles = require 'server.hunt.collectibles'
local trees = require 'server.hunt.trees'

lib.callback.register('xt-xmas:server:getSpawns', function(source)
    if not guard.rate(source, 'spawns', 2000) then
        return { success = false, error = 'error.too_fast' }
    end

    local player = players.await(source)
    if not player then
        return { success = false, error = 'error.not_loaded' }
    end

    return collectibles.spawns(player)
end)

players.callback('collect', 1000, function(source, player, spawnId)
    local id = math.tointeger(tonumber(spawnId))
    if not id then
        return guard.refuse(source, 'collect', 'error.invalid_request')
    end

    return collectibles.collect(source, player, id)
end)

players.callback('searchTree', 1000, function(source, player, treeId)
    local id = math.tointeger(tonumber(treeId))
    if not id then
        return guard.refuse(source, 'searchTree', 'error.invalid_request')
    end

    return trees.search(source, player, id)
end)
