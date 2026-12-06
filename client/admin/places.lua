-- The admin page's Locations tab on this client: distances, teleporting and placing spots with the entity placer
local shared = require 'configs.shared'
local nui = require 'client.core.nui'

local PREVIEW = { spawns = shared.items.candy_cane?.model or 'w_me_candy_xm3', fights = 'prop_roadcone02a' }
local CHOICES = { trees = shared.treeModels, decor = shared.decorationModels }
local OBJECT = { spawns = 'xt-xmas:pickup:%d', trees = 'xt-xmas:tree:%d', decor = 'xt-xmas:decor:%d' }
local KINDS = { spawns = true, trees = true, decor = true, fights = true }

local places = {}

local function listed(kind, model)
    for _, choice in ipairs(CHOICES[kind] or {}) do
        if choice == model then return true end
    end

    return false
end

local function done(result, key, args)
    if result.success then
        nui.notify(key, 'success', args)
    else
        nui.notify(result.error, 'error')
    end
end

local function place(kind, model, id, heading)
    local handle = id and OBJECT[kind] and xtlib.objects.get(OBJECT[kind]:format(id))
    local entity = handle and handle.entity
    if entity and DoesEntityExist(entity) then SetEntityVisible(entity, false, false) end

    local result = xtlib.entityplacer.place(model, { kind = 'object', heading = heading, snapToGround = kind ~= 'decor' })

    if entity and DoesEntityExist(entity) then SetEntityVisible(entity, true, false) end
    if not result then return end

    local c = result.coords
    return { x = c.x, y = c.y, z = c.z, w = result.heading }
end

local function placing(kind, model, work)
    if xtlib.entityplacer.isPlacing() then
        return { success = false, error = 'error.placing' }
    end

    if type(model) ~= 'string' or not IsModelInCdimage(joaat(model)) then
        return { success = false, error = 'error.bad_model' }
    end

    CreateThread(function()
        nui.close()
        work()
        nui.openAdmin({ tab = 'locations', kind = kind })
    end)

    return { success = true }
end

nui.handle('adminPlaces', function(args)
    local kind = type(args) == 'table' and args.kind
    local result = nui.await('adminPlaces', { kind = kind })
    if not result.success then return result end

    local here = GetEntityCoords(cache.ped)
    for _, entry in ipairs(result.places) do
        local c = entry.coords
        entry.distance = math.floor(#(here - vec3(c.x, c.y, c.z)))
    end

    table.sort(result.places, function(a, b) return a.distance < b.distance end)

    local models = {}
    for _, model in ipairs(CHOICES[kind] or {}) do
        if IsModelInCdimage(joaat(model)) then models[#models + 1] = model end
    end

    result.models = models
    return result
end)

nui.handle('placeTeleport', function(args)
    if type(args) ~= 'table' then return { success = false, error = 'error.invalid_request' } end

    local x, y, z = tonumber(args.x), tonumber(args.y), tonumber(args.z)
    if not (x and y and z) then return { success = false, error = 'error.invalid_request' } end

    nui.close()
    SetEntityCoords(cache.ped, x, y, z + 0.5, false, false, false, false)

    return { success = true }
end)

nui.handle('placeMove', function(args)
    if type(args) ~= 'table' then return { success = false, error = 'error.invalid_request' } end

    local kind, id = args.kind, math.tointeger(args.id)
    if not KINDS[kind] or not id then return { success = false, error = 'error.invalid_request' } end

    local model = CHOICES[kind] and type(args.model) == 'string' and args.model or PREVIEW[kind]
    local heading = tonumber(args.heading)
    local title = type(args.label) == 'string' and args.label or ('#%d'):format(id)

    return placing(kind, model, function()
        local coords = place(kind, model, id, heading)
        if coords then
            done(nui.await('adminMovePlace', { kind = kind, id = id, coords = coords }), 'notify.place_moved', { title })
        end
    end)
end)

nui.handle('placeAdd', function(args)
    if type(args) ~= 'table' or not KINDS[args.kind] then return { success = false, error = 'error.invalid_request' } end

    local kind = args.kind
    local model = PREVIEW[kind]

    if CHOICES[kind] then
        model = args.model
        if not listed(kind, model) then return { success = false, error = 'error.invalid_request' } end
    end

    local name = kind == 'fights' and args.name or nil
    if kind == 'fights' and (type(name) ~= 'string' or not name:find('%S')) then
        return { success = false, error = 'error.invalid_request' }
    end

    return placing(kind, model, function()
        local coords = place(kind, model)
        if not coords then return end

        local result = nui.await('adminAddPlace', { kind = kind, coords = coords, model = CHOICES[kind] and model or nil, name = name })
        done(result, 'notify.place_added', { locale(('places.one.%s'):format(kind)), result.place?.id })
    end)
end)

function places.close()
    if xtlib.entityplacer.isPlacing() then xtlib.entityplacer.cancel() end
end

return places
