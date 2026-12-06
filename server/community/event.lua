-- The Great Snowball Fight: a timed zone at a snowball fight spot where every player inside has their snowballs topped up.
local config = require 'configs.server'
local players = require 'server.core.players'

local ox_inventory = exports.ox_inventory
local settings = config.event or {}

local MINUTES = math.tointeger(settings.minutes) or 15
local RADIUS = tonumber(settings.radius) or 60.0
local ITEM = settings.item or 'WEAPON_SNOWBALL'
local AMOUNT = math.tointeger(settings.snowballs) or 10
local REFILL = math.max(5, math.tointeger(settings.refill) or 15)

local current
local runs = 0

local function publish()
    local zone = current and { name = current.name, coords = current.coords, radius = RADIUS } or nil
    GlobalState:set('xt-xmas:event', zone, true)
end

local function topUp(zone)
    for src in pairs(players.all()) do
        local ped = GetPlayerPed(src)

        if ped ~= 0 and #(GetEntityCoords(ped) - zone.coords) <= RADIUS then
            local missing = AMOUNT - (ox_inventory:GetItemCount(src, ITEM) or 0)

            if missing > 0 and ox_inventory:CanCarryItem(src, ITEM, missing) then
                ox_inventory:AddItem(src, ITEM, missing)
            end
        end
    end
end

publish()

local event = {}

---@return boolean stopped false when none was on
function event.stop()
    if not current then return false end

    lib.print.info(('snowball fight at %s ended'):format(current.name))
    current = nil
    publish()
    TriggerClientEvent('xt-xmas:client:notify', -1, { key = 'notify.event_ended', type = 'inform' })

    return true
end

---@param spot { id: integer, name: string, coords: vector3 }
---@return boolean started false when one is already on
function event.start(spot)
    if current then return false end

    runs += 1
    local run = runs
    current = { run = run, name = spot.name, coords = spot.coords, endsAt = os.time() + MINUTES * 60 }

    publish()
    TriggerClientEvent('xt-xmas:client:notify', -1, { key = 'notify.event_started', type = 'success', args = { spot.name }, duration = 10000 })
    lib.print.info(('snowball fight started at %s (spot %d) for %d minutes'):format(spot.name, spot.id, MINUTES))

    CreateThread(function()
        while current and current.run == run do
            local left = current.endsAt - os.time()
            if left <= 0 then
                event.stop()
                return
            end

            topUp(current)
            Wait(math.min(REFILL, left) * 1000)
        end
    end)

    return true
end

---@return { minutes: integer, radius: number, snowballs: integer }
function event.settings()
    return { minutes = MINUTES, radius = RADIUS, snowballs = AMOUNT }
end

---@return { name: string, secondsLeft: integer }?
function event.get()
    return current and { name = current.name, secondsLeft = math.max(0, current.endsAt - os.time()) } or nil
end

return event
