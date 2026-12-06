-- The advent calendar: each door's state for a character, and opening one.
local config = require 'configs.server'
local season = require 'server.core.season'
local players = require 'server.core.players'
local guard = require 'server.core.guard'
local karma = require 'server.karma.karma'
local give = require 'server.workshop.give'

local settings = config.advent or {}
local catchUp = settings.catchUp == true

local bonus = math.tointeger((config.karmaFor or {}).advent) or 0
if bonus < 0 then
    lib.print.warn('karmaFor.advent must be 0 or more; using 0')
    bonus = 0
end

local doors = {}
for door = 1, 24 do
    local gift = settings.doors and settings.doors[door]

    if give.check(gift, ('advent.doors[%d]'):format(door)) then
        doors[door] = { give = gift, prize = give.prize(gift) }
    end
end

local function doorDay(key)
    local month, day = key:match('^%d+-(%d+)-(%d+)$')
    month, day = tonumber(month), tonumber(day)

    if month == 12 then return day end

    return month < 7 and 32 or 0
end

local function stateOf(player, door, now)
    if player.doors[door] then return 'claimed' end
    if door == now then return 'open' end
    if door > now then return 'locked' end
    if catchUp and now <= 31 then return 'catchup' end

    return 'missed'
end

local nobody, five = { doors = {} }, doorDay('2026-12-05')
assert(doorDay('2026-11-30') == 0 and five == 5 and doorDay('2027-01-02') == 32)
assert(stateOf(nobody, 5, five) == 'open' and stateOf(nobody, 6, five) == 'locked')
assert(stateOf({ doors = { [3] = true } }, 3, five) == 'claimed' and stateOf(nobody, 3, 32) == 'missed')
assert(stateOf(nobody, 3, doorDay('2026-12-28')) == (catchUp and 'catchup' or 'missed'))

local advent = {}

---@param player table
---@return { today: integer, doors: table[] }
function advent.state(player)
    local now = doorDay(season.day())
    local list = {}

    for door = 1, 24 do
        local state = stateOf(player, door, now)
        local entry = state ~= 'locked' and doors[door]

        list[door] = { door = door, state = state, prize = entry and entry.prize or nil }
    end

    return { today = now <= 24 and now or 0, doors = list }
end

---@param src number
---@param player table
---@param door integer
---@return table
function advent.open(src, player, door)
    local state = stateOf(player, door, doorDay(season.day()))

    if state == 'claimed' then
        return { success = false, error = 'error.already_claimed' }
    end

    if state == 'locked' then
        return { success = false, error = 'error.door_locked' }
    end

    if state == 'missed' then
        return { success = false, error = 'error.door_missed' }
    end

    local entry = doors[door]
    if not entry then
        return guard.refuse(src, 'openAdventDoor', 'error.invalid_request')
    end

    if not give.canCarry(src, entry.give) then
        return { success = false, error = 'error.cannot_carry' }
    end

    if not players.claimDoor(player, door) then
        return { success = false, error = 'error.already_claimed' }
    end

    if players.get(src) ~= player then
        players.unclaimDoor(player, door)
        return { success = false, error = 'error.failed' }
    end

    if not give.pay(src, player, entry.give, ('xt-xmas advent door %d'):format(door)) then
        players.unclaimDoor(player, door)
        lib.print.error(('paying advent door %d to player %s failed; the door was closed again'):format(door, src))

        return { success = false, error = 'error.failed' }
    end

    if bonus > 0 then karma.add(src, bonus, 'advent') end

    return { success = true, door = { door = door, state = 'claimed', reward = entry.prize } }
end

return advent
