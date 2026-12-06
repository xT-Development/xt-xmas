-- xtlib.blips: map blips by id, always shown or only while the player is within a distance
---@class BlipData
---@field coords vector3
---@field sprite? integer
---@field color? integer
---@field scale? number
---@field label? string
---@field alpha? integer
---@field shortRange? boolean
---@field display? integer
---@field category? integer
---@field distance? number
---@field onShow? fun(handle: BlipHandle)
---@field onHide? fun(handle: BlipHandle)

---@class BlipHandle
---@field id string
---@field blip integer?
---@field point CPoint?
---@field data BlipData

xtlib = xtlib or {}

local entries = {}
local created = {}

xtlib.blips = {}

local function show(handle)
    local data = handle.data
    local blip = AddBlipForCoord(data.coords.x, data.coords.y, data.coords.z)
    created[blip] = true

    SetBlipSprite(blip, data.sprite or 1)
    SetBlipColour(blip, data.color or 0)
    SetBlipScale(blip, data.scale or 0.8)
    SetBlipAsShortRange(blip, data.shortRange ~= false)
    SetBlipDisplay(blip, data.display or 4)
    SetBlipAlpha(blip, data.alpha or 255)

    if data.category then SetBlipCategory(blip, data.category) end

    if data.label then
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(data.label)
        EndTextCommandSetBlipName(blip)
    end

    handle.blip = blip
    if data.onShow then data.onShow(handle) end
end

local function hide(handle)
    if not handle.blip or entries[handle.id] ~= handle then return end

    if handle.data.onHide then handle.data.onHide(handle) end

    created[handle.blip] = nil
    RemoveBlip(handle.blip)
    handle.blip = nil
end

---@param id string
---@param data BlipData
---@return BlipHandle
function xtlib.blips.create(id, data)
    if type(id) ~= 'string' then error('xtlib.blips.create: id must be a string') end

    data = data or {}
    if data.coords == nil then error(('xtlib.blips.create %s: coords is required'):format(id)) end

    xtlib.blips.destroy(id)

    local handle = { id = id, data = data }
    entries[id] = handle

    if data.distance then
        handle.point = lib.points.new({
            coords = data.coords,
            distance = data.distance,
            onEnter = function() show(handle) end,
            onExit = function() hide(handle) end,
        })
    else
        show(handle)
    end

    return handle
end

---@param id string
---@return BlipHandle?
function xtlib.blips.get(id)
    return entries[id]
end

---@param id string
---@return boolean
function xtlib.blips.destroy(id)
    local handle = entries[id]
    if not handle then return false end

    hide(handle)
    if handle.point then handle.point:remove() end

    entries[id] = nil
    return true
end

---@return string[]
function xtlib.blips.list()
    local ids = {}
    for id in pairs(entries) do
        ids[#ids + 1] = id
    end

    return ids
end

AddEventHandler('onResourceStop', function(resource)
    if resource ~= cache.resource then return end

    for blip in pairs(created) do
        if DoesBlipExist(blip) then RemoveBlip(blip) end
    end
end)
