-- Admin location manager: list, add, move, rename, delete and respawn hunt spawns, trees, decorations and snowball fight spots.
local places = require 'server.world.places'
local season = require 'server.core.season'

local function refreshPickups()
    TriggerClientEvent('xt-xmas:client:refreshSpawns', -1)
end

local function gate(data, needsId)
    if type(data) ~= 'table' or not places.isKind(data.kind) then
        return nil, { success = false, error = 'error.invalid_request' }
    end

    local id = needsId and math.tointeger(tonumber(data.id))
    if needsId and not (id and places.get(data.kind, id)) then
        return nil, { success = false, error = 'error.place_missing' }
    end

    return id
end

local function row(kind, entry)
    local c = entry.coords
    return {
        id = entry.id,
        model = entry.model,
        name = entry.name,
        coords = { x = c.x, y = c.y, z = c.z, w = type(c) == 'vector4' and c.w or nil },
        item = kind == 'spawns' and season.item(entry.id) or nil,
    }
end

local adminPlaces = {}

---@param data { kind: string }
function adminPlaces.list(_, data)
    local _, refused = gate(data)
    if refused then return refused end

    local list = {}
    for i, entry in ipairs(places.list(data.kind)) do
        list[i] = row(data.kind, entry)
    end

    return { success = true, places = list }
end

---@param src number
---@param data { kind: string, coords: table, model?: string, name?: string }
function adminPlaces.add(src, data)
    local _, refused = gate(data)
    if refused then return refused end

    local entry = places.add(data.kind, data.coords, data.model, data.name)
    if not entry then
        return { success = false, error = 'error.invalid_request' }
    end

    lib.print.info(('admin %s added %s %d at %s'):format(src, data.kind, entry.id, entry.coords))
    return { success = true, place = row(data.kind, entry) }
end

---@param src number
---@param data { kind: string, id: integer, coords: table }
function adminPlaces.move(src, data)
    local id, refused = gate(data, true)
    if refused then return refused end

    local entry = places.move(data.kind, id, data.coords)
    if not entry then
        return { success = false, error = 'error.invalid_request' }
    end

    if data.kind == 'spawns' and season.item(id) then refreshPickups() end

    lib.print.info(('admin %s moved %s %d to %s'):format(src, data.kind, id, entry.coords))
    return { success = true, place = row(data.kind, entry) }
end

---@param src number
---@param data { kind: string, id: integer, name: string }
function adminPlaces.rename(src, data)
    local id, refused = gate(data, true)
    if refused then return refused end

    local entry = places.rename(data.kind, id, data.name)
    if not entry then
        return { success = false, error = 'error.invalid_request' }
    end

    lib.print.info(('admin %s renamed %s %d to %s'):format(src, data.kind, id, entry.name))
    return { success = true, place = row(data.kind, entry) }
end

---@param src number
---@param data { kind: string, id: integer }
function adminPlaces.remove(src, data)
    local id, refused = gate(data, true)
    if refused then return refused end

    places.remove(data.kind, id)
    if data.kind == 'spawns' and season.drop(id) then refreshPickups() end

    lib.print.info(('admin %s deleted %s %d'):format(src, data.kind, id))
    return { success = true }
end

---@param src number
---@param data { kind: string, id: integer }
function adminPlaces.respawn(src, data)
    local id, refused = gate(data, true)
    if refused then return refused end

    if data.kind == 'fights' then
        return { success = false, error = 'error.invalid_request' }
    end

    if data.kind == 'spawns' then
        if not season.item(id) and not season.activate(id) then
            return { success = false, error = 'error.failed' }
        end

        refreshPickups()
    else
        places.republish()
    end

    lib.print.info(('admin %s respawned %s %d'):format(src, data.kind, id))
    return { success = true, place = row(data.kind, places.get(data.kind, id)) }
end

return adminPlaces
