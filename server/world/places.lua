-- Admin-editable locations kept in data/locations.json, seeded from the configs on first run
local shared = require 'configs.shared'
local seed = require 'configs.locations'

local FILE = 'data/locations.json'
local BROKEN = 'data/locations.broken.json'
local KINDS = { spawns = true, trees = true, decor = true, fights = true }
local PROPS = { trees = true, decor = true }
local NAME_LENGTH = 48

local allowed = { trees = {}, decor = {} }
for _, model in ipairs(shared.treeModels or {}) do allowed.trees[model] = true end
for _, model in ipairs(shared.decorationModels or {}) do allowed.decor[model] = true end

local store
local rev = 0

local function seedKind(kind)
    local list = {}

    if kind == 'spawns' then
        for i = 1, #(seed.spawns or {}) do
            list[i] = { id = i, coords = xtlib.to.coords(seed.spawns[i]) }
        end
    elseif kind == 'fights' then
        for i, spot in ipairs(seed.fights or {}) do
            list[i] = { id = i, name = xtlib.to.text(spot.name, NAME_LENGTH) or ('Spot %d'):format(i), coords = xtlib.to.coords(spot.coords) }
        end
    else
        for i, entry in ipairs((kind == 'trees' and shared.trees or shared.decorations) or {}) do
            list[i] = { id = i, model = entry.model, coords = xtlib.to.coords(entry.coords, true) }
        end
    end

    return list
end

local function fromSeed()
    local data = { next = {} }

    for kind in pairs(KINDS) do
        data[kind] = seedKind(kind)
        data.next[kind] = #data[kind] + 1
    end

    return data
end

local function round(v)
    return v and math.floor(v * 1000 + 0.5) / 1000
end

local function save()
    local out = { next = store.next }

    for kind in pairs(KINDS) do
        out[kind] = {}

        for i, entry in ipairs(store[kind]) do
            local c = entry.coords
            local w = PROPS[kind] and c.w or nil
            out[kind][i] = { id = entry.id, model = entry.model, name = entry.name, coords = { x = round(c.x), y = round(c.y), z = round(c.z), w = round(w) } }
        end
    end

    if not SaveResourceFile(cache.resource, FILE, json.encode(out, { indent = true }), -1) then
        lib.print.error(('could not write %s (is the data folder there?); location changes will be lost on restart'):format(FILE))
    end
end

local function load()
    local raw = LoadResourceFile(cache.resource, FILE)
    if not raw then
        store = fromSeed()
        save()
        lib.print.info(('created %s from the configs'):format(FILE))
        return
    end

    local ok, data = pcall(json.decode, raw)
    if not ok or type(data) ~= 'table' then
        SaveResourceFile(cache.resource, BROKEN, raw, -1)
        lib.print.error(('%s is unreadable; copied it to %s and started from the configs'):format(FILE, BROKEN))
        store = fromSeed()
        save()
        return
    end

    store = { next = {} }
    local seeded = false

    for kind in pairs(KINDS) do
        store[kind] = {}
        local top = 0

        if data[kind] == nil then
            store[kind] = seedKind(kind)
            top = #store[kind]
            seeded = true
        end

        for _, entry in ipairs(type(data[kind]) == 'table' and data[kind] or {}) do
            local id = math.tointeger(entry.id)
            local coords = xtlib.to.coords(entry.coords, PROPS[kind])
            local name = kind == 'fights' and xtlib.to.text(entry.name, NAME_LENGTH)

            if id and coords and (not PROPS[kind] or xtlib.to.model(entry.model)) and (kind ~= 'fights' or name) then
                store[kind][#store[kind] + 1] = { id = id, model = PROPS[kind] and entry.model or nil, name = name or nil, coords = coords }
                top = math.max(top, id)
            else
                lib.print.warn(('%s: skipped a bad %s entry'):format(FILE, kind))
            end
        end

        local nextId = type(data.next) == 'table' and math.tointeger(data.next[kind]) or 1
        store.next[kind] = math.max(nextId, top + 1)
    end

    if seeded then save() end
end

local function publish()
    rev += 1
    local world = { rev = rev, trees = {}, decor = {} }

    for kind in pairs(PROPS) do
        for i, entry in ipairs(store[kind]) do
            world[kind][i] = { id = entry.id, model = entry.model, coords = entry.coords }
        end
    end

    GlobalState:set('xt-xmas:places', world, true)
end

local function find(kind, id)
    for i, entry in ipairs(store[kind]) do
        if entry.id == id then return entry, i end
    end
end

load()
publish()

local places = {}

---@param kind any
---@return boolean
function places.isKind(kind)
    return KINDS[kind] == true
end

---@param kind 'spawns'|'trees'|'decor'|'fights'
---@return { id: integer, model: string?, name: string?, coords: vector3|vector4 }[]
function places.list(kind)
    return store[kind]
end

---@param kind 'spawns'|'trees'|'decor'|'fights'
---@param id integer
---@return { id: integer, model: string?, name: string?, coords: vector3|vector4 }?
function places.get(kind, id)
    return (find(kind, id))
end

---@param kind 'spawns'|'trees'|'decor'|'fights'
---@param coords table
---@param model? string
---@param name? string
---@return table? entry
function places.add(kind, coords, model, name)
    coords = xtlib.to.coords(coords, PROPS[kind])
    if not coords then return end
    if PROPS[kind] and not allowed[kind][model] then return end

    name = kind == 'fights' and xtlib.to.text(name, NAME_LENGTH) or nil
    if kind == 'fights' and not name then return end

    local entry = { id = store.next[kind], model = PROPS[kind] and model or nil, name = name, coords = coords }
    store.next[kind] += 1
    store[kind][#store[kind] + 1] = entry

    save()
    if PROPS[kind] then publish() end

    return entry
end

---@param kind 'spawns'|'trees'|'decor'|'fights'
---@param id integer
---@param coords table
---@return table? entry
function places.move(kind, id, coords)
    local entry = find(kind, id)
    coords = xtlib.to.coords(coords, PROPS[kind])
    if not entry or not coords then return end

    entry.coords = coords
    save()
    if PROPS[kind] then publish() end

    return entry
end

---@param kind 'fights'
---@param id integer
---@param name string
---@return table? entry
function places.rename(kind, id, name)
    local entry = kind == 'fights' and find(kind, id)
    name = xtlib.to.text(name, NAME_LENGTH)
    if not entry or not name then return end

    entry.name = name
    save()

    return entry
end

---@param kind 'spawns'|'trees'|'decor'|'fights'
---@param id integer
---@return boolean
function places.remove(kind, id)
    local _, index = find(kind, id)
    if not index then return false end

    table.remove(store[kind], index)
    save()
    if PROPS[kind] then publish() end

    return true
end

places.republish = publish

return places
