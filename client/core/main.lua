-- Client entry point: player lifecycle, server events and the world state handler.
local bridge = require 'bridge'
local config = require 'configs.client'
local nui = require 'client.core.nui'
local santa = require 'client.world.santa'
local trees = require 'client.world.trees'
local decor = require 'client.world.decor'
local event = require 'client.world.event'
local collectibles = require 'client.hunt.collectibles'
local places = require 'client.admin.places'

local loaded = false

xtlib.interact.use(config.interact)

local function load()
    loaded = true

    local placed = GlobalState['xt-xmas:places']

    santa.create()
    trees.create(placed?.trees)
    collectibles.refresh()
    decor.setPlaces(placed?.decor)
    decor.apply(GlobalState['xt-xmas:world'])
    event.show(GlobalState['xt-xmas:event'])
end

local function unload()
    loaded = false

    nui.close()
    places.close()
    santa.destroy()
    trees.destroy()
    collectibles.destroy()
    decor.destroy()
    event.hide()
end

bridge.onPlayerLoaded(load)
bridge.onPlayerUnloaded(unload)

AddStateBagChangeHandler('xt-xmas:world', 'global', function(_, _, value)
    if loaded then decor.apply(value) end
end)

AddStateBagChangeHandler('xt-xmas:event', 'global', function(_, _, value)
    if loaded then event.show(value) end
end)

AddStateBagChangeHandler('xt-xmas:places', 'global', function(_, _, value)
    if not loaded then return end

    trees.create(value?.trees)
    decor.setPlaces(value?.decor)
end)

RegisterNetEvent('xt-xmas:client:refreshSpawns', function()
    if GetInvokingResource() then return end
    if loaded then collectibles.refresh() end
end)

RegisterNetEvent('xt-xmas:client:openAdmin', function()
    if GetInvokingResource() then return end
    if loaded then nui.openAdmin() end
end)

RegisterNetEvent('xt-xmas:client:notify', function(data)
    if GetInvokingResource() then return end
    nui.notify(data.key, data.type, data.args, data.duration)
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= cache.resource then return end
    unload()
end)
