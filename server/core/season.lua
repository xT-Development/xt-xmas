-- The season clock: season year, today's day key, the daily roll and today's pickup set.
local config = require 'configs.server'
local shared = require 'configs.shared'
local places = require 'server.world.places'
local db = require 'server.core.db'

assert(lib.checkDependency('ox_lib', '3.32.2'))

local resetHour = math.tointeger(config.dailyResetHour)
if not resetHour or resetHour < 0 or resetHour > 23 then
    lib.print.warn('dailyResetHour must be a whole hour from 0 to 23; using 6')
    resetHour = 6
end

local perDay = math.tointeger(config.spawnsPerDay)
if not perDay or perDay < 0 or perDay > 100 then
    lib.print.warn('spawnsPerDay must be a whole number from 0 to 100; using 20')
    perDay = 20
end

local weighted, spawnable = {}, {}
for item, data in pairs(shared.items) do
    if type(data.weight) == 'number' and data.weight > 0 then
        weighted[#weighted + 1] = { data.weight, item }
        spawnable[item] = true
    end
end

local picker = #weighted > 0 and lib.selector:new(weighted)
if not picker then lib.print.warn('no entry in items has a weight; no pickups will spawn') end

local function clockDay()
    return os.date('%Y-%m-%d', os.time() - resetHour * 3600)
end

local function seasonOf(day)
    local year, month = day:match('^(%d+)-(%d+)')
    year, month = tonumber(year), tonumber(month)
    return month >= 7 and year or year - 1
end

assert(seasonOf('2026-07-01') == 2026 and seasonOf('2026-12-05') == 2026 and seasonOf('2027-01-02') == 2026)
assert(seasonOf('2027-06-30') == 2026 and seasonOf('2027-07-01') == 2027)

local current = { day = clockDay(), list = {}, items = {} }
current.season = seasonOf(current.day)

local listeners = {}
local ready = promise.new()

local function roll()
    local ids = {}
    for i, spawn in ipairs(places.list('spawns')) do
        ids[i] = spawn.id
    end

    table.shuffle(ids)

    local list = {}
    for i = 1, picker and math.min(perDay, #ids) or 0 do
        list[i] = { ids[i], picker:getRandomWeighted() }
    end

    return list
end

local function restore(raw)
    if not raw then return end

    local ok, data = pcall(json.decode, raw)
    if not ok or type(data) ~= 'table' then
        lib.print.warn('the stored pickup set is unreadable; rolling a new one')
        return
    end

    if data.day ~= current.day or type(data.set) ~= 'table' then return end

    local list = {}
    for i = 1, #data.set do
        local entry = data.set[i]
        local id = type(entry) == 'table' and math.tointeger(entry[1])
        if not id or not places.get('spawns', id) or not spawnable[entry[2]] then return end

        list[i] = { id, entry[2] }
    end

    return list
end

local function apply(day, list)
    local items = {}
    for i = 1, #list do
        items[list[i][1]] = list[i][2]
    end

    current = { day = day, season = seasonOf(day), list = list, items = items }
end

local function save()
    local encoded = json.encode({ day = current.day, set = current.list })

    if #encoded > 2048 then
        lib.print.warn('today\'s pickup set is too large to store; a restart today rolls a new one')
        return
    end

    db.setWorld('spawns', encoded)
end

local function newDay(day)
    local previous = current.season
    apply(day, roll())

    for i = 1, #listeners do
        listeners[i](day, current.season ~= previous)
    end

    save()
    TriggerClientEvent('xt-xmas:client:refreshSpawns', -1)
    lib.print.info(('new day %s with %d pickups'):format(day, #current.list))
end

db.ready(function()
    local list = restore(db.getWorld().spawns)

    if list then
        apply(current.day, list)
    else
        apply(current.day, roll())
        save()
    end

    ready:resolve()

    lib.cron.new('* * * * *', function()
        local day = clockDay()
        if day ~= current.day then newDay(day) end
    end)
end)

local season = {}

---@return string
function season.day()
    return current.day
end

---@return integer
function season.id()
    return current.season
end

---@param id integer
---@return string?
function season.item(id)
    return current.items[id]
end

---@return { [1]: integer, [2]: string }[]
function season.list()
    return current.list
end

---@return integer
function season.resetsAt()
    local now = os.time()
    local date = os.date('*t', now)
    date.hour, date.min, date.sec = resetHour, 0, 0

    local at = os.time(date)
    return at > now and at or at + 86400
end

---@param id integer
---@return string? item
function season.activate(id)
    if current.items[id] or not picker or not places.get('spawns', id) then return end

    local item = picker:getRandomWeighted()
    current.list[#current.list + 1] = { id, item }
    current.items[id] = item
    save()

    return item
end

---@param id integer
---@return boolean
function season.drop(id)
    if not current.items[id] then return false end

    for i = #current.list, 1, -1 do
        if current.list[i][1] == id then table.remove(current.list, i) end
    end

    current.items[id] = nil
    save()

    return true
end

---@param cb fun(day: string, newSeason: boolean)
function season.onNewDay(cb)
    listeners[#listeners + 1] = cb
end

---@param cb fun()
function season.ready(cb)
    CreateThread(function()
        Citizen.Await(ready)
        cb()
    end)
end

return season
