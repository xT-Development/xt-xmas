-- xtlib.peds and xtlib.objects: client-local peds and props by id, a lib.points point each that spawns the entity while the player is near and deletes it when they leave
---@class PedData
---@field model string | integer
---@field coords vector3 | vector4
---@field heading? number
---@field distance? number
---@field freeze? boolean
---@field invincible? boolean
---@field blockEvents? boolean
---@field scenario? string
---@field animDict? string
---@field animName? string
---@field animFlag? integer
---@field interact? table options for xtlib.interact, added on spawn and removed on despawn
---@field onSpawn? fun(handle: PedHandle, entity: integer)
---@field onDespawn? fun(handle: PedHandle)

---@class PedHandle
---@field id string
---@field entity integer?
---@field point CPoint
---@field coords vector3
---@field heading number
---@field data PedData

---@class PedsModule
---@field create fun(id: string, data: PedData): PedHandle
---@field get fun(id: string): PedHandle?
---@field destroy fun(id: string): boolean
---@field list fun(): string[]
---@field setCoords fun(id: string, coords: vector3 | vector4, heading?: number): boolean

---@class ObjectData
---@field model string | integer
---@field coords vector3 | vector4
---@field heading? number
---@field rotation? vector3
---@field distance? number
---@field freeze? boolean
---@field invincible? boolean
---@field collision? boolean
---@field snapToGround? boolean
---@field interact? table options for xtlib.interact, added on spawn and removed on despawn
---@field onSpawn? fun(handle: ObjectHandle, entity: integer)
---@field onDespawn? fun(handle: ObjectHandle)

---@class ObjectHandle
---@field id string
---@field entity integer?
---@field point CPoint
---@field coords vector3
---@field rotation vector3
---@field data ObjectData

---@class ObjectsModule
---@field create fun(id: string, data: ObjectData): ObjectHandle
---@field get fun(id: string): ObjectHandle?
---@field destroy fun(id: string): boolean
---@field list fun(): string[]
---@field setCoords fun(id: string, coords: vector3 | vector4, rotation?: number | vector3): boolean

---@class EntityKind
---@field name string the xtlib key, 'peds' or 'objects', used in messages
---@field orient fun(handle: table, coords: vector3 | vector4, rotation?: number | vector3) stores the heading or rotation create and setCoords were given
---@field prepare? fun(handle: table): fun()? streams extra assets before the session check, may yield; returns what frees them if the spawn is dropped
---@field create fun(handle: table, hash: integer): integer?, string? creates the entity, or returns nil and why
---@field setup fun(handle: table, entity: integer) applies the kind's own options to the new entity

xtlib = xtlib or {}

local ASSET_TIMEOUT = 10000
local DEFAULT_DISTANCE = 50.0
local PED_TYPE = 0
local SCENARIO_DELAY = 0
local ROTATION_ORDER = 2

local created = {}

local function deleteIfExists(entity)
    created[entity] = nil
    if DoesEntityExist(entity) then DeleteEntity(entity) end
end

---@param kind EntityKind
local function newKind(kind)
    local name = kind.name
    local entries = {}
    local sessions = {}
    local module = {}

    local function warn(id, message)
        lib.print.warn(('xtlib.%s[%s]: %s'):format(name, id, message))
    end

    local function nextSession(id)
        sessions[id] = (sessions[id] or 0) + 1
        return sessions[id]
    end

    local function spawn(handle, session)
        local id = handle.id
        local data = handle.data
        local hash = type(data.model) == 'string' and joaat(data.model) or data.model

        local ok, err = pcall(lib.requestModel, hash, ASSET_TIMEOUT)
        if not ok then
            warn(id, ('model %s: %s'):format(tostring(data.model), err))
            SetModelAsNoLongerNeeded(hash)
            return
        end

        local release = kind.prepare and kind.prepare(handle)

        if entries[id] ~= handle or sessions[id] ~= session then
            SetModelAsNoLongerNeeded(hash)
            if release then release() end
            return
        end

        local entity, reason = kind.create(handle, hash)
        SetModelAsNoLongerNeeded(hash)

        if not entity or not DoesEntityExist(entity) then
            warn(id, reason or 'could not create the entity')
            if release then release() end
            return
        end

        created[entity] = true
        SetEntityAsMissionEntity(entity, true, true)

        if data.freeze ~= false then FreezeEntityPosition(entity, true) end
        if data.invincible ~= false then SetEntityInvincible(entity, true) end

        kind.setup(handle, entity)

        handle.entity = entity
        if data.interact then xtlib.interact.addLocalEntity(entity, data.interact) end
        if data.onSpawn then data.onSpawn(handle, entity) end
    end

    local function despawn(handle)
        if entries[handle.id] ~= handle then return end

        nextSession(handle.id)
        if not handle.entity then return end

        if handle.data.onDespawn then handle.data.onDespawn(handle) end
        if handle.data.interact then xtlib.interact.removeLocalEntity(handle.entity) end

        deleteIfExists(handle.entity)
        handle.entity = nil
    end

    local function attachPoint(handle)
        handle.point = lib.points.new({
            coords = handle.coords,
            distance = handle.data.distance or DEFAULT_DISTANCE,
            onEnter = function()
                local session = nextSession(handle.id)
                CreateThread(function() spawn(handle, session) end)
            end,
            onExit = function() despawn(handle) end,
        })
    end

    function module.create(id, data)
        if type(id) ~= 'string' then error(('xtlib.%s.create: id must be a string'):format(name)) end

        data = data or {}

        local modelType = type(data.model)
        if modelType ~= 'string' and modelType ~= 'number' then
            error(('xtlib.%s.create %s: model is required'):format(name, id))
        end

        if data.coords == nil then error(('xtlib.%s.create %s: coords is required'):format(name, id)) end
        if data.interact and not xtlib.interact then
            error(('xtlib.%s.create %s: interact needs the interact module, sync it and add it to client_scripts'):format(name, id))
        end

        module.destroy(id)

        local coords = data.coords
        local handle = { id = id, coords = vec3(coords.x, coords.y, coords.z), data = data }
        kind.orient(handle, coords, data.rotation or data.heading)

        entries[id] = handle
        attachPoint(handle)

        return handle
    end

    function module.get(id)
        return entries[id]
    end

    function module.destroy(id)
        local handle = entries[id]
        if not handle then return false end

        despawn(handle)
        handle.point:remove()

        entries[id] = nil
        sessions[id] = nil

        return true
    end

    function module.list()
        local ids = {}
        for id in pairs(entries) do
            ids[#ids + 1] = id
        end

        return ids
    end

    function module.setCoords(id, coords, rotation)
        local handle = entries[id]
        if not handle then return false end

        despawn(handle)
        handle.point:remove()

        handle.coords = vec3(coords.x, coords.y, coords.z)
        kind.orient(handle, coords, rotation)

        attachPoint(handle)

        return true
    end

    return module
end

---@type PedsModule
xtlib.peds = newKind({
    name = 'peds',

    orient = function(handle, coords, heading)
        handle.heading = type(heading) == 'number' and heading or coords.w or handle.heading or 0.0
    end,

    -- streamed before the session check, so lib.playAnim never yields once the ped exists
    prepare = function(handle)
        local data = handle.data
        if data.scenario or not data.animDict or not data.animName then return end

        local ok, err = pcall(lib.requestAnimDict, data.animDict, ASSET_TIMEOUT)
        if not ok then
            lib.print.warn(('xtlib.peds[%s]: %s'):format(handle.id, err))
            RemoveAnimDict(data.animDict)
            return
        end

        return function() RemoveAnimDict(data.animDict) end
    end,

    create = function(handle, hash)
        if not IsModelAPed(hash) then return nil, ('model %s is not a ped'):format(tostring(handle.data.model)) end

        local coords = handle.coords
        return CreatePed(PED_TYPE, hash, coords.x, coords.y, coords.z, handle.heading, false, false)
    end,

    setup = function(handle, entity)
        local data = handle.data

        if data.blockEvents ~= false then SetBlockingOfNonTemporaryEvents(entity, true) end

        if data.scenario then
            TaskStartScenarioInPlace(entity, data.scenario, SCENARIO_DELAY, true)
        elseif data.animDict and data.animName and HasAnimDictLoaded(data.animDict) then
            lib.playAnim(entity, data.animDict, data.animName, nil, nil, nil, data.animFlag or 1)
        end
    end,
})

---@type ObjectsModule
xtlib.objects = newKind({
    name = 'objects',

    orient = function(handle, coords, rotation)
        if type(rotation) == 'number' then
            handle.rotation = vec3(0.0, 0.0, rotation)
        elseif rotation then
            handle.rotation = vec3(rotation.x, rotation.y, rotation.z)
        elseif coords.w then
            handle.rotation = vec3(0.0, 0.0, coords.w)
        else
            handle.rotation = handle.rotation or vec3(0.0, 0.0, 0.0)
        end
    end,

    create = function(handle, hash)
        if IsModelAPed(hash) or IsModelAVehicle(hash) then
            return nil, ('model %s is not an object'):format(tostring(handle.data.model))
        end

        local coords = handle.coords
        return CreateObjectNoOffset(hash, coords.x, coords.y, coords.z, false, false, false)
    end,

    setup = function(handle, entity)
        local data = handle.data
        local rotation = handle.rotation

        SetEntityRotation(entity, rotation.x, rotation.y, rotation.z, ROTATION_ORDER, false)

        if data.snapToGround then PlaceObjectOnGroundProperly(entity) end
        if data.collision == false then SetEntityCollision(entity, false, false) end
    end,
})

AddEventHandler('onResourceStop', function(resource)
    if resource ~= cache.resource then return end

    for entity in pairs(created) do
        deleteIfExists(entity)
    end
end)
