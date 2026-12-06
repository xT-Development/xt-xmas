-- Per-player guards: rate limits, a busy lock, server-side proximity checks and throttled refusal logs.
local config = require 'configs.server'

local last = {}
local busy = {}

local radii = {}
for kind, default in pairs({ workshop = 6.0, collect = 4.0, tree = 5.0 }) do
    local radius = config.radius and config.radius[kind]

    if type(radius) ~= 'number' or radius <= 0 then
        lib.print.warn(('radius.%s must be a number above 0; using %s'):format(kind, default))
        radius = default
    end

    radii[kind] = radius
end

local guard = {}

---@param src number
---@param action string
---@param ms integer
---@return boolean
function guard.rate(src, action, ms)
    local now = GetGameTimer()
    local bucket = last[src]

    if not bucket then
        bucket = {}
        last[src] = bucket
    end

    if bucket[action] and now - bucket[action] < ms then return false end

    bucket[action] = now
    return true
end

---@param src number
---@return boolean
function guard.lock(src)
    local now = GetGameTimer()
    if busy[src] and now - busy[src] < 10000 then return false end

    busy[src] = now
    return true
end

---@param src number
function guard.unlock(src)
    busy[src] = nil
end

---@param src number
---@param coords vector3 | vector4
---@param kind 'workshop' | 'collect' | 'tree' which configs.server radius applies
---@return boolean
function guard.near(src, coords, kind)
    local ped = GetPlayerPed(src)
    if ped == 0 then return false end

    local pos = GetEntityCoords(ped)
    return #(pos.xy - coords.xy) <= radii[kind] and math.abs(pos.z - coords.z) <= 3.0
end

---@param src number
---@param action string
---@param key string
---@return { success: false, error: string }
function guard.refuse(src, action, key)
    if guard.rate(src, 'refusal', 10000) then
        lib.print.warn(('player %s was refused %s: %s'):format(src, action, key))
    end

    return { success = false, error = key }
end

---@param src number
function guard.clear(src)
    last[src] = nil
    busy[src] = nil
end

AddEventHandler('playerDropped', function()
    guard.clear(source)
end)

return guard
