-- Server exports other resources call to read and change a player's holiday karma, plus the 1.x names.
local players = require 'server.core.players'
local karma = require 'server.karma.karma'

local function amountOf(amount)
    local n = math.tointeger(tonumber(amount))
    if not n or n < 1 or n > players.bounds.max then return end

    return n
end

---@param source number
---@return integer?
local function getKarma(source)
    return karma.get(math.tointeger(tonumber(source)))
end

---@param source number
---@param amount integer
---@param reason? string
---@return integer?
local function addKarma(source, amount, reason)
    local n = amountOf(amount)
    if not n then return end

    return karma.add(math.tointeger(tonumber(source)), n, type(reason) == 'string' and reason or nil)
end

---@param source number
---@param amount integer
---@param reason? string
---@return integer?
local function removeKarma(source, amount, reason)
    local n = amountOf(amount)
    if not n then return end

    return karma.add(math.tointeger(tonumber(source)), -n, type(reason) == 'string' and reason or nil)
end

---@param source number
---@param value integer
---@return integer?
local function setKarma(source, value)
    local n = math.tointeger(tonumber(value))
    if not n then return end

    return (karma.set(math.tointeger(tonumber(source)), n, 'export'))
end

---@param source number
---@return string?
local function getKarmaTier(source)
    local value = getKarma(source)
    return value and karma.tierOf(value)
end

exports('GetKarma', getKarma)
exports('AddKarma', addKarma)
exports('RemoveKarma', removeKarma)
exports('SetKarma', setKarma)
exports('GetKarmaTier', getKarmaTier)

exports('getHolidayKarma', getKarma)
exports('increaseHolidayKarma', addKarma)
exports('decreaseHolidayKarma', removeKarma)
exports('setHolidayKarma', setKarma)
