-- xtlib.interact: interaction options sent to ox_target or sleepless_interact, whichever the resource declares
---@alias InteractSystem 'ox_target' | 'sleepless_interact'

xtlib = xtlib or {}

local SYSTEMS = { ox_target = true, sleepless_interact = true }

local SHARED = {
    'addGlobalPed', 'removeGlobalPed', 'addGlobalVehicle', 'removeGlobalVehicle',
    'addGlobalObject', 'removeGlobalObject', 'addGlobalPlayer', 'removeGlobalPlayer',
    'addModel', 'removeModel', 'addEntity', 'removeEntity', 'addLocalEntity', 'removeLocalEntity',
}

local declared

xtlib.interact = {}

---@return InteractSystem
function xtlib.interact.system()
    if declared then return declared end
    return GetResourceState('sleepless_interact') == 'started' and 'sleepless_interact' or 'ox_target'
end

---@param system? 'auto' | InteractSystem
function xtlib.interact.use(system)
    if system ~= nil and system ~= 'auto' and not SYSTEMS[system] then
        lib.print.warn(('xtlib.interact: unknown system %s, using auto'):format(tostring(system)))
        system = nil
    end

    declared = system ~= 'auto' and system or nil
end

local function usesSleepless()
    return xtlib.interact.system() == 'sleepless_interact'
end

-- sleepless_interact answers exports.ox_target too and the last one started wins, so take ox_target's own function
local function oxTarget(name)
    local found
    TriggerEvent(('__cfx_export_ox_target_%s'):format(name), function(fn)
        local ref = type(fn) == 'table' and fn.__cfx_functionReference
        if type(ref) == 'string' and ref:find('ox_target:', 1, true) == 1 then found = fn end
    end)

    if not found then error(('xtlib.interact: ox_target is not started (no export %s)'):format(name)) end
    return found
end

for i = 1, #SHARED do
    local name = SHARED[i]
    xtlib.interact[name] = function(...)
        if usesSleepless() then return exports.sleepless_interact[name](nil, ...) end
        return oxTarget(name)(...)
    end
end

---@param coords vector3 | vector4
---@param options table | table[]
---@param radius? number ox_target's sphere size; sleepless_interact uses each option's distance
---@return string | number id for removeCoords
function xtlib.interact.addCoords(coords, options, radius)
    coords = vec3(coords.x, coords.y, coords.z)
    if usesSleepless() then return exports.sleepless_interact:addCoords(coords, options) end

    return oxTarget('addSphereZone')({ coords = coords, radius = radius, options = options })
end

---@param id string | number
function xtlib.interact.removeCoords(id)
    if usesSleepless() then return exports.sleepless_interact:removeCoords(id) end
    oxTarget('removeZone')(id)
end

---@param state boolean
function xtlib.interact.disable(state)
    if usesSleepless() then return exports.sleepless_interact:disableInteract(state) end
    oxTarget('disableTargeting')(state)
end
