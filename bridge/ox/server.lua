-- Server bridge for ox_core
local shared = require 'bridge.shared'

local Ox = require '@ox_core.lib.init'
local COUNTS_UP_WHEN_FULL = { hunger = true, thirst = true }

local SELECT_NAME = 'SELECT fullName FROM characters WHERE stateId = ?'

local bridge = {}

local function getPlayer(source)
    local player = Ox.GetPlayer(source)
    return player and player.charId and player or nil
end

local function toJob(player, name, onDuty)
    local grade = player.getGroup(name)
    local group = Ox.GetGroup(name)
    local role = group and group.accountRoles and group.accountRoles[tostring(grade)]

    return {
        name = name,
        label = group and group.label or name,
        grade = grade,
        gradeLabel = group and group.grades[grade] or tostring(grade),
        isBoss = role == 'owner' or role == 'manager',
        onDuty = onDuty,
    }
end

function bridge.getPlayers()
    local players = Ox.GetPlayers()
    local sources = {}

    for i = 1, #players do
        if players[i].charId then
            sources[#sources + 1] = players[i].source
        end
    end

    return sources
end

function bridge.getCharId(source)
    local player = getPlayer(source)
    return player and player.stateId
end

function bridge.getCharName(source)
    local player = getPlayer(source)
    return player and player.get('name')
end

function bridge.getSourceByCharId(charId)
    local player = Ox.GetPlayerFromFilter({ stateId = charId })
    return player and player.source
end

function bridge.getGroups(source)
    local player = getPlayer(source)
    return player and player.getGroups() or {}
end

function bridge.hasGroup(source, group, grade)
    return shared.hasGroup(bridge.getGroups(source), group, grade)
end

function bridge.getJob(source)
    local player = getPlayer(source)
    if not player then return end

    local activeGroup = player.get('activeGroup')
    local name = activeGroup or player.getGroupByType('job')
    if not name then return end

    return toJob(player, name, activeGroup == name)
end

function bridge.setJob(source, job, grade)
    local player = getPlayer(source)
    local group = Ox.GetGroup(job)
    if not player or not group then return false end

    local current = group.type and player.getGroupByType(group.type)
    if current and current ~= job then
        player.setGroup(current, 0)
    end

    if player.getGroup(job) ~= grade and player.setGroup(job, grade) ~= true then return false end

    return player.setActiveGroup(job) == true
end

function bridge.getDutyCount(jobs)
    if type(jobs) == 'string' then jobs = { jobs } end

    local count = 0
    for i = 1, #jobs do
        count += GlobalState[('%s:activeCount'):format(jobs[i])] or 0
    end

    return count
end

function bridge.getMoney(source, moneyType)
    local player = getPlayer(source)
    if not player then return 0 end

    if moneyType == 'cash' then
        return exports.ox_inventory:GetItemCount(source, 'money') or 0
    end

    local account = moneyType == 'bank' and player.getAccount()
    return account and account.get('balance') or 0
end

function bridge.addMoney(source, amount, moneyType, reason)
    local player = getPlayer(source)
    if not player or amount <= 0 then return false end

    if moneyType == 'cash' then
        return exports.ox_inventory:AddItem(source, 'money', amount) == true
    end

    local account = moneyType == 'bank' and player.getAccount()
    return account and account.addBalance({ amount = amount, message = reason }).success == true or false
end

function bridge.removeMoney(source, amount, moneyType, reason)
    local player = getPlayer(source)
    if not player or amount <= 0 then return false end

    if moneyType == 'cash' then
        if bridge.getMoney(source, 'cash') < amount then return false end
        return exports.ox_inventory:RemoveItem(source, 'money', amount) == true
    end

    local account = moneyType == 'bank' and player.getAccount()
    if not account then return false end

    return account.removeBalance({ amount = amount, message = reason, overdraw = false }).success == true
end

function bridge.addStatus(source, status, amount)
    local player = getPlayer(source)
    if not player then return false end

    if COUNTS_UP_WHEN_FULL[status] then amount = -amount end

    if amount < 0 then
        return player.removeStatus(status, -amount) == true
    end

    return player.addStatus(status, amount) == true
end

function bridge.getCharNameById(charId)
    local player = Ox.GetPlayerFromFilter({ stateId = charId })
    if player then return player.get('name') end

    return MySQL.scalar.await(SELECT_NAME, { charId })
end

function bridge.getOfflineMoney(charId)
    local account = Ox.GetCharacterAccount(charId)
    if not account then return end

    local source = bridge.getSourceByCharId(charId)
    return {
        cash = source and bridge.getMoney(source, 'cash') or nil,
        bank = account.get('balance'),
    }
end

function bridge.addOfflineMoney(charId, amount, moneyType)
    local source = bridge.getSourceByCharId(charId)
    if source then return bridge.addMoney(source, amount, moneyType) end
    if moneyType ~= 'bank' or amount <= 0 then return false end

    local account = Ox.GetCharacterAccount(charId)
    return account and account.addBalance({ amount = amount }).success == true or false
end

function bridge.removeOfflineMoney(charId, amount, moneyType)
    local source = bridge.getSourceByCharId(charId)
    if source then return bridge.removeMoney(source, amount, moneyType) end
    if moneyType ~= 'bank' or amount <= 0 then return false end

    local account = Ox.GetCharacterAccount(charId)
    return account and account.removeBalance({ amount = amount, overdraw = false }).success == true or false
end

function bridge.onPlayerLoaded(cb)
    AddEventHandler('ox:playerLoaded', function(playerId)
        cb(playerId)
    end)

    CreateThread(function()
        local players = bridge.getPlayers()
        for i = 1, #players do
            cb(players[i])
        end
    end)
end

function bridge.onPlayerUnloaded(cb)
    AddEventHandler('ox:playerLogout', function(playerId)
        cb(playerId)
    end)
end

return bridge
