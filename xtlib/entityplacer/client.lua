-- xtlib.entityplacer: lets the player aim a ped or object preview from the camera and place it
local IsControlJustPressed = IsControlJustPressed
local IsDisabledControlJustPressed = IsDisabledControlJustPressed
local IsDisabledControlPressed = IsDisabledControlPressed
local IsEntityDead = IsEntityDead
local GetEntityCoords = GetEntityCoords
local GetEntityRotation = GetEntityRotation
local SetEntityCoordsNoOffset = SetEntityCoordsNoOffset
local SetEntityHeading = SetEntityHeading
local SetEntityRotation = SetEntityRotation
local PlaceObjectOnGroundProperly = PlaceObjectOnGroundProperly

---@alias PlacerKind 'object' | 'ped'

---@class PlacerOptions
---@field kind? PlacerKind
---@field maxDistance? number
---@field heading? number
---@field snapToGround? boolean
---@field offset? vector3
---@field allowedMaterials? table<integer, true>

---@class PlacementResult
---@field kind PlacerKind
---@field model string | integer
---@field coords vector3
---@field heading number
---@field rotation vector3

xtlib = xtlib or {}

local MODEL_TIMEOUT = 10000
local RAY_FLAGS = 1 | 16
local RAY_IGNORE = 4
local RAY_REACH = 15.0
local ROTATION_ORDER = 2
local PREVIEW_ALPHA = 180
local INVALID_PED_ALPHA = 70
local PED_FEET_TO_ROOT = 1.0
local DEFAULT_MAX_DISTANCE = 10.0

local ROTATE_STEP = 5.0
local ROTATE_FINE = 1.0
local HEIGHT_STEP = 0.05
local HEIGHT_FINE = 0.01

local CONTROL = {
    confirm = 38,
    cancel = 177,
    pause = 200,
    scrollUp = 15,
    scrollDown = 14,
    fine = 21,
    height = 36,
    snap = 47,
}

local DISABLED = { 14, 15, 16, 17, 24, 25, 36, 37, 38, 44, 47, 140, 141, 142, 200 }

local active

xtlib.entityplacer = {}

local function buildText(state)
    local lines = {
        ('**Place %s**'):format(state.kind),
        '[E] Confirm',
        '[Backspace] Cancel',
        '[Scroll] Rotate',
        '[Ctrl + Scroll] Raise / lower',
        '[Shift] Fine adjust',
    }

    if state.kind == 'object' then
        lines[#lines + 1] = ('[G] Snap to ground: %s'):format(state.snap and 'on' or 'off')
    end

    return table.concat(lines, '  \n')
end

local function showText(state)
    state.text = buildText(state)
    lib.showTextUI(state.text, { position = 'left-center' })
end

local function setInvalid(state, invalid)
    if state.invalid == invalid then return end

    state.invalid = invalid

    if state.kind == 'ped' then
        SetEntityAlpha(state.entity, invalid and INVALID_PED_ALPHA or PREVIEW_ALPHA, false)
    else
        SetEntityDrawOutline(state.entity, invalid)
    end
end

local function cleanup(state)
    if state.entity and DoesEntityExist(state.entity) then DeleteEntity(state.entity) end
    state.entity = nil

    local open, text = lib.isTextUIOpen()
    if open and text == state.text then lib.hideTextUI() end
end

local function resolveKind(hash, kind)
    if IsModelAVehicle(hash) then return nil, 'vehicles cannot be placed' end

    local isPed = IsModelAPed(hash)
    if kind == 'ped' and not isPed then return nil, 'model is not a ped' end
    if kind == 'object' and isPed then return nil, 'model is not an object' end

    return kind or (isPed and 'ped' or 'object')
end

local function createPreview(kind, hash)
    local coords = GetEntityCoords(cache.ped)
    local entity

    if kind == 'ped' then
        entity = CreatePed(0, hash, coords.x, coords.y, coords.z, 0.0, false, false)
        SetBlockingOfNonTemporaryEvents(entity, true)
    else
        entity = CreateObjectNoOffset(hash, coords.x, coords.y, coords.z, false, false, false)
    end

    if not DoesEntityExist(entity) then return end

    SetEntityAlpha(entity, PREVIEW_ALPHA, false)
    SetEntityCollision(entity, false, false)
    SetEntityInvincible(entity, true)
    FreezeEntityPosition(entity, true)

    return entity
end

local function loadPreview(state, hash)
    local ok, err = pcall(lib.requestModel, hash, MODEL_TIMEOUT)
    if not ok then lib.print.warn(('xtlib.entityplacer: %s'):format(err)) end

    if ok and active == state then
        state.entity = createPreview(state.kind, hash)
        if not state.entity then lib.print.warn('xtlib.entityplacer: could not create the preview') end
    end

    SetModelAsNoLongerNeeded(hash)
    return state.entity ~= nil
end

local function positionPreview(state, point)
    local entity = state.entity

    if state.kind == 'ped' then
        local feet = point + vec3(0.0, 0.0, state.height)
        SetEntityCoordsNoOffset(entity, feet.x, feet.y, feet.z + PED_FEET_TO_ROOT, false, false, false)
        SetEntityHeading(entity, state.heading)

        return feet, vec3(0.0, 0.0, state.heading)
    end

    SetEntityCoordsNoOffset(entity, point.x, point.y, point.z, false, false, false)
    SetEntityRotation(entity, 0.0, 0.0, state.heading, ROTATION_ORDER, false)

    if state.snap then PlaceObjectOnGroundProperly(entity) end

    local coords = GetEntityCoords(entity)
    if state.height ~= 0.0 then
        coords += vec3(0.0, 0.0, state.height)
        SetEntityCoordsNoOffset(entity, coords.x, coords.y, coords.z, false, false, false)
    end

    return coords, GetEntityRotation(entity, ROTATION_ORDER)
end

local function cancelPressed()
    if IsEntityDead(cache.ped) then return true end
    if IsControlJustPressed(0, CONTROL.cancel) then return true end

    return IsDisabledControlJustPressed(0, CONTROL.pause)
end

local function handleInput(state)
    local fine = IsDisabledControlPressed(0, CONTROL.fine)
    local scroll = (IsDisabledControlJustPressed(0, CONTROL.scrollUp) and 1 or 0)
        - (IsDisabledControlJustPressed(0, CONTROL.scrollDown) and 1 or 0)

    if scroll ~= 0 then
        if IsDisabledControlPressed(0, CONTROL.height) then
            state.height += scroll * (fine and HEIGHT_FINE or HEIGHT_STEP)
        else
            state.heading = (state.heading + scroll * (fine and ROTATE_FINE or ROTATE_STEP)) % 360.0
        end
    end

    if state.kind == 'object' and IsDisabledControlJustPressed(0, CONTROL.snap) then
        state.snap = not state.snap
        showText(state)
    end
end

local function aim(state, model, options)
    local maxDistance = options.maxDistance or DEFAULT_MAX_DISTANCE
    local allowed = options.allowedMaterials
    local placed, rotation

    while active == state do
        lib.disableControls()

        if cancelPressed() then return end

        handleInput(state)

        -- yields until the probe lands (one frame), which paces this loop in place of a Wait(0)
        local hit, _, point, _, material = lib.raycast.fromCamera(RAY_FLAGS, RAY_IGNORE, maxDistance + RAY_REACH)

        -- a resource with use_experimental_fxv2_oal gets true here, any other gets 1
        if hit == true or hit == 1 then
            if options.offset then point += options.offset end

            placed, rotation = positionPreview(state, point)

            local tooFar = #(GetEntityCoords(cache.ped) - placed) > maxDistance
            setInvalid(state, tooFar or (allowed ~= nil and not allowed[material]))
        else
            setInvalid(state, true)
        end

        if placed and not state.invalid and IsDisabledControlJustPressed(0, CONTROL.confirm) then
            return {
                kind = state.kind,
                model = model,
                coords = placed,
                heading = state.heading,
                rotation = rotation,
            }
        end
    end
end

---@param model string | integer
---@param options? PlacerOptions
---@return PlacementResult?
function xtlib.entityplacer.place(model, options)
    if active then
        lib.print.warn('xtlib.entityplacer: already placing')
        return
    end

    options = options or {}

    local hash = type(model) == 'string' and joaat(model) or model
    if not IsModelValid(hash) then
        lib.print.warn(('xtlib.entityplacer: invalid model %s'):format(tostring(model)))
        return
    end

    local kind, err = resolveKind(hash, options.kind)
    if not kind then
        lib.print.warn(('xtlib.entityplacer: %s (%s)'):format(err, tostring(model)))
        return
    end

    local state = {
        kind = kind,
        heading = options.heading or 0.0,
        height = 0.0,
        snap = kind == 'object' and options.snapToGround == true,
        invalid = false,
    }

    active = state

    local result
    if loadPreview(state, hash) then
        SetEntityDrawOutlineColor(255, 70, 70, 255)
        showText(state)
        lib.disableControls:Add(DISABLED)
        result = aim(state, model, options)
        lib.disableControls:Remove(DISABLED)
    end

    cleanup(state)
    if active == state then active = nil end

    return result
end

local function moduleFor(kind)
    local module = kind == 'ped' and xtlib.peds or kind == 'object' and xtlib.objects
    if not module then
        error(('xtlib.entityplacer: placing a %s needs the entities module, sync it and add it to client_scripts'):format(kind))
    end

    return module
end

local function toModuleData(kind, data, result)
    local merged = table.clone(data)
    merged.coords = result.coords

    if kind == 'ped' then
        merged.heading = result.heading
    else
        merged.heading = nil
        merged.rotation = result.rotation
    end

    return merged
end

---@param kind PlacerKind
---@param id string
---@param data PedData | ObjectData
---@param options? PlacerOptions
---@return PedHandle | ObjectHandle | nil
function xtlib.entityplacer.create(kind, id, data, options)
    local module = moduleFor(kind)

    options = table.clone(options or {})
    options.kind = kind

    local result = xtlib.entityplacer.place(data.model, options)
    if not result then return end

    return module.create(id, toModuleData(kind, data, result))
end

---@param kind PlacerKind
---@param id string
---@param options? PlacerOptions
---@return boolean
function xtlib.entityplacer.move(kind, id, options)
    local module = moduleFor(kind)
    local handle = module.get(id)
    if not handle then return false end

    options = table.clone(options or {})
    options.kind = kind
    options.heading = options.heading or handle.heading or handle.rotation.z

    local hidden = handle.entity
    if hidden then SetEntityVisible(hidden, false, false) end

    local result = xtlib.entityplacer.place(handle.data.model, options)

    if hidden and DoesEntityExist(hidden) then SetEntityVisible(hidden, true, false) end
    if not result or module.get(id) ~= handle then return false end

    return module.setCoords(id, result.coords, kind == 'ped' and result.heading or result.rotation)
end

---@return boolean
function xtlib.entityplacer.isPlacing()
    return active ~= nil
end

function xtlib.entityplacer.cancel()
    active = nil
end

AddEventHandler('onResourceStop', function(resource)
    if resource ~= cache.resource or not active then return end

    local state = active
    active = nil
    cleanup(state)
end)
