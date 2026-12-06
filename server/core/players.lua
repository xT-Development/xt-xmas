-- Loaded characters: karma, snowball hits, balances, today's claims and opened doors, and the gate every player callback goes through.
local bridge = require 'bridge'
local shared = require 'configs.shared'
local db = require 'server.core.db'
local season = require 'server.core.season'
local guard = require 'server.core.guard'

local min, max = math.tointeger(shared.karma.min), math.tointeger(shared.karma.max)
if not min or not max or min >= max or min < -32768 or max > 32767 then
    lib.print.warn('karma.min and karma.max must be whole numbers with min below max; using 0 and 100')
    min, max = 0, 100
end

local start = math.tointeger(shared.karma.start)
if not start or start < min or start > max then
    start = math.clamp(50, min, max)
    lib.print.warn(('karma.start must be a whole number from karma.min to karma.max; using %d'):format(start))
end

local loaded = {}

local players = {}

players.bounds = { min = min, max = max, start = start }

local function loadCharacter(src)
    local charId = bridge.getCharId(src)
    if not charId then return end

    local name = bridge.getCharName(src) or GetPlayerName(src) or ''
    local length = utf8.len(name)

    if not length then
        name = ''
    elseif length > 64 then
        name = name:sub(1, utf8.offset(name, 65) - 1)
    end

    local id, day = season.id(), season.day()
    local karma, hits = db.loadPlayer(id, charId, name, start)
    local balances, claims, doors = {}, {}, {}

    local rows = db.getBalances(id, charId)
    for i = 1, #rows do
        balances[rows[i].item] = rows[i].amount
    end

    rows = db.getClaims(charId, day)
    for i = 1, #rows do
        claims[rows[i].claim] = true
    end

    rows = db.getDoors(charId, ('%d-12-01'):format(id), ('%d-12-24'):format(id))
    for i = 1, #rows do
        doors[rows[i].door] = true
    end

    if bridge.getCharId(src) ~= charId then return end
    if season.day() ~= day then return loadCharacter(src) end

    loaded[src] = {
        src = src,
        charId = charId,
        name = name,
        season = id,
        day = day,
        karma = karma,
        hits = hits,
        balances = balances,
        claims = claims,
        doors = doors,
    }

    Player(src).state:set('xt-xmas:karma', karma, true)
end

bridge.onPlayerLoaded(function(src)
    season.ready(function()
        loadCharacter(src)
    end)
end)

bridge.onPlayerUnloaded(function(src)
    loaded[src] = nil
    guard.clear(src)
    Player(src).state:set('xt-xmas:karma', nil, true)
end)

AddEventHandler('playerDropped', function()
    loaded[source] = nil
end)

season.onNewDay(function(day, newSeason)
    for src, player in pairs(loaded) do
        player.day = day
        player.claims = {}

        if newSeason then
            CreateThread(function()
                loadCharacter(src)
            end)
        end
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end

    for src in pairs(loaded) do
        Player(src).state:set('xt-xmas:karma', nil, true)
    end
end)

---@param src number?
---@return table?
function players.get(src)
    return loaded[src]
end

---@param src number
---@return table?
function players.await(src)
    if loaded[src] or not bridge.getCharId(src) then return loaded[src] end

    local ok, player = pcall(lib.waitFor, function()
        if loaded[src] then return loaded[src] end
        if not bridge.getCharId(src) then return false end
    end, nil, 10000)

    if not ok then lib.print.warn(('player %s did not finish loading within 10 s'):format(src)) end

    return ok and player or nil
end

---@return table<number, table>
function players.all()
    return loaded
end

---@param name string
---@param ms integer
---@param handler fun(source: number, player: table, ...): table
function players.callback(name, ms, handler)
    lib.callback.register(('xt-xmas:server:%s'):format(name), function(source, ...)
        local player = loaded[source]
        if not player then
            return { success = false, error = 'error.not_loaded' }
        end

        if not guard.rate(source, name, ms) then
            return { success = false, error = 'error.too_fast' }
        end

        return handler(source, player, ...)
    end)
end

---@param player table
---@return table<string, integer>
function players.balances(player)
    local balances = {}

    for item in pairs(shared.items) do
        balances[item] = player.balances[item] or 0
    end

    return balances
end

---@param player table
---@param karma integer
function players.setKarma(player, karma)
    player.karma = karma

    if loaded[player.src] == player then
        Player(player.src).state:set('xt-xmas:karma', karma, true)
    end

    db.setKarma(player.season, player.charId, karma)
end

---@param player table
---@param item string
---@param amount integer
---@return integer
function players.addBalance(player, item, amount)
    db.addBalance(player.season, player.charId, item, amount)
    player.balances[item] = (player.balances[item] or 0) + amount

    return player.balances[item]
end

---@param player table
---@param cost table<string, integer>
---@param sign 1 | -1
function players.adjust(player, cost, sign)
    for item, amount in pairs(cost) do
        player.balances[item] = (player.balances[item] or 0) + amount * sign
    end
end

---@param player table
---@param day string
---@param key string
---@return boolean
function players.claim(player, day, key)
    if not db.claim(player.charId, day, key) then return false end
    if player.day == day then player.claims[key] = true end

    return true
end

---@param player table
---@param day string
---@param key string
function players.unclaim(player, day, key)
    db.unclaim(player.charId, day, key)
    if player.day == day then player.claims[key] = nil end
end

---@param player table
---@param door integer
---@return boolean
function players.claimDoor(player, door)
    if not db.claim(player.charId, ('%d-12-%02d'):format(player.season, door), 'advent') then return false end

    player.doors[door] = true
    return true
end

---@param player table
---@param door integer
function players.unclaimDoor(player, door)
    db.unclaim(player.charId, ('%d-12-%02d'):format(player.season, door), 'advent')
    player.doors[door] = nil
end

return players
