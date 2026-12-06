-- The one place a configured gift (item, balance, cash or karma) is checked, described and paid.
local bridge = require 'bridge'
local shared = require 'configs.shared'
local players = require 'server.core.players'
local karma = require 'server.karma.karma'

local ox_inventory = exports.ox_inventory

local give = {}

---@param gift table?
---@param key string
---@return boolean
function give.check(gift, key)
    local count = type(gift) == 'table' and math.tointeger(gift.count)
    local valid = count and count >= 1

    if valid and gift.kind == 'item' then
        valid = type(gift.name) == 'string' and ox_inventory:Items(gift.name) ~= nil
    elseif valid and gift.kind == 'balance' then
        valid = type(gift.name) == 'string' and shared.items[gift.name] ~= nil
    elseif valid and gift.kind == 'money' then
        valid = gift.account == 'cash' or gift.account == 'bank'
    elseif valid then
        valid = gift.kind == 'karma'
    end

    if not valid then lib.print.warn(('%s is not a valid gift; skipped'):format(key)) end

    return valid == true
end

---@param gift table
---@return { kind: string, name: string?, label: string, count: integer }
function give.prize(gift)
    local label

    if gift.kind == 'item' then
        local item = ox_inventory:Items(gift.name)
        label = item and item.label or gift.name
    elseif gift.kind == 'balance' then
        label = locale(('collectible.%s'):format(gift.name))
    else
        label = locale(('prize.%s'):format(gift.kind))
    end

    return { kind = gift.kind, name = gift.name, label = label, count = gift.count }
end

---@param src number
---@param gift table
---@return boolean
function give.canCarry(src, gift)
    return gift.kind ~= 'item' or ox_inventory:CanCarryItem(src, gift.name, gift.count) == true
end

---@param src number
---@param player table
---@param gift table
---@param reason string
---@return boolean
function give.pay(src, player, gift, reason)
    if gift.kind == 'item' then
        return ox_inventory:AddItem(src, gift.name, gift.count) == true
    end

    if gift.kind == 'money' then
        return bridge.addMoney(src, gift.count, gift.account, reason)
    end

    if gift.kind == 'balance' then
        players.addBalance(player, gift.name, gift.count)
        return true
    end

    return karma.add(src, gift.count, reason) ~= nil
end

return give
