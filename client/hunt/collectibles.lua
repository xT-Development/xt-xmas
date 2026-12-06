-- Today's collectible pickups for this player, and picking them up.
local shared = require 'configs.shared'
local config = require 'configs.client'
local nui = require 'client.core.nui'

local session = 0
local active = {}
local collecting = false
local collectSeconds = config.collectSeconds

if type(collectSeconds) ~= 'number' or not (collectSeconds > 0) then
    lib.print.warn('configs.client collectSeconds must be a number above 0, using 2')
    collectSeconds = 2
end

local collectibles = {}

local function remove(spawnId)
    xtlib.objects.destroy(('xt-xmas:pickup:%d'):format(spawnId))
    active[spawnId] = nil
end

local function collect(spawnId)
    if collecting or lib.progressActive() then return end
    collecting = true

    if lib.progressBar({
        duration = math.floor(collectSeconds * 1000),
        label = locale('progress.collect'),
        useWhileDead = false,
        canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'pickup_object', clip = 'pickup_low' },
    }) then
        local result = nui.await('collect', spawnId)

        if result.success then
            remove(spawnId)
            nui.notify('notify.collected', 'success', { locale(('collectible.%s'):format(result.item)), result.balance })
        else
            if result.error == 'error.already_collected' or result.error == 'error.not_active' then remove(spawnId) end
            nui.notify(result.error, 'error')
        end
    end

    collecting = false
end

local function create(spawn)
    local model = shared.items[spawn.item]?.model

    if not model or not IsModelInCdimage(joaat(model)) then
        lib.print.warn(('items.%s.model is missing or not in the game files'):format(spawn.item))
        return
    end

    active[spawn.id] = true

    xtlib.objects.create(('xt-xmas:pickup:%d'):format(spawn.id), {
        model = model,
        coords = spawn.coords,
        distance = 40.0,
        snapToGround = true,
        interact = {
            {
                name = 'xt-xmas:collect',
                icon = 'fa-solid fa-hand',
                label = locale('target.collect'),
                distance = 2.0,
                onSelect = function() collect(spawn.id) end,
            },
        },
    })
end

function collectibles.destroy()
    session += 1

    for spawnId in pairs(active) do
        remove(spawnId)
    end
end

function collectibles.refresh()
    collectibles.destroy()
    local token = session

    CreateThread(function()
        for _ = 1, 5 do
            local result = nui.await('getSpawns')
            if token ~= session then return end

            if result.success then
                for i = 1, #result.spawns do
                    create(result.spawns[i])
                end

                return
            end

            Wait(2500)
            if token ~= session then return end
        end

        lib.print.warn('could not load the spawns for today')
    end)
end

return collectibles
