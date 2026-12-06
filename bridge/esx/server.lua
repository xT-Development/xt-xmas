-- Server bridge for ESX (es_extended)
local shared = require 'bridge.shared'

local ESX = exports.es_extended:getSharedObject()
local ACCOUNTS = { cash = 'money', bank = 'bank' }
local ESX_STATUS_PER_POINT = 10000

local SELECT_NAME = 'SELECT firstname, lastname FROM users WHERE identifier = ?'
local SELECT_ACCOUNTS = 'SELECT accounts FROM users WHERE identifier = ?'
local ADD_MONEY = [[
    UPDATE users SET accounts = JSON_SET(accounts, ?, JSON_EXTRACT(accounts, ?) + ?)
    WHERE identifier = ?
]]
local REMOVE_MONEY = [[
    UPDATE users SET accounts = JSON_SET(accounts, ?, JSON_EXTRACT(accounts, ?) - ?)
    WHERE identifier = ? AND JSON_EXTRACT(accounts, ?) >= ?
]]

local bridge = {}

function bridge.getPlayers()
    local players = ESX.GetExtendedPlayers()
    local sources = {}

    for i = 1, #players do
        sources[i] = players[i].source
    end

    return sources
end

function bridge.getCharId(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    return xPlayer and xPlayer.identifier
end

function bridge.getCharName(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    return xPlayer and xPlayer.getName()
end

function bridge.getSourceByCharId(charId)
    local xPlayer = ESX.GetPlayerFromIdentifier(charId)
    return xPlayer and xPlayer.source
end

function bridge.getGroups(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    return xPlayer and { [xPlayer.job.name] = xPlayer.job.grade } or {}
end

function bridge.hasGroup(source, group, grade)
    return shared.hasGroup(bridge.getGroups(source), group, grade)
end

function bridge.getJob(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end

    local job = xPlayer.job
    return {
        name = job.name,
        label = job.label,
        grade = job.grade,
        gradeLabel = job.grade_label,
        isBoss = job.grade_name == 'boss',
        onDuty = job.onDuty ~= false,
    }
end

function bridge.setJob(source, job, grade)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer or not ESX.DoesJobExist(job, grade) then return false end

    xPlayer.setJob(job, grade)
    return true
end

function bridge.getDutyCount(jobs)
    if type(jobs) == 'string' then jobs = { jobs } end

    local count = 0
    for i = 1, #jobs do
        local players = ESX.GetExtendedPlayers('job', jobs[i])

        for j = 1, #players do
            if players[j].job.onDuty ~= false then
                count += 1
            end
        end
    end

    return count
end

function bridge.getMoney(source, moneyType)
    local xPlayer = ESX.GetPlayerFromId(source)
    local account = xPlayer and ACCOUNTS[moneyType] and xPlayer.getAccount(ACCOUNTS[moneyType])
    return account and account.money or 0
end

function bridge.addMoney(source, amount, moneyType, reason)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer or not ACCOUNTS[moneyType] or amount <= 0 then return false end

    xPlayer.addAccountMoney(ACCOUNTS[moneyType], amount, reason)
    return true
end

function bridge.removeMoney(source, amount, moneyType, reason)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer or not ACCOUNTS[moneyType] or amount <= 0 then return false end
    if bridge.getMoney(source, moneyType) < amount then return false end

    xPlayer.removeAccountMoney(ACCOUNTS[moneyType], amount, reason)
    return true
end

function bridge.addStatus(source, status, amount)
    if status ~= 'hunger' and status ~= 'thirst' then return false end
    if not ESX.GetPlayerFromId(source) then return false end

    local event = amount < 0 and 'esx_status:remove' or 'esx_status:add'
    TriggerClientEvent(event, source, status, math.abs(amount) * ESX_STATUS_PER_POINT)
    return true
end

function bridge.getCharNameById(charId)
    local xPlayer = ESX.GetPlayerFromIdentifier(charId)
    if xPlayer then return xPlayer.getName() end

    local row = MySQL.single.await(SELECT_NAME, { charId })
    return row and ('%s %s'):format(row.firstname, row.lastname)
end

function bridge.getOfflineMoney(charId)
    local xPlayer = ESX.GetPlayerFromIdentifier(charId)
    if xPlayer then
        return { cash = xPlayer.getAccount('money').money, bank = xPlayer.getAccount('bank').money }
    end

    local stored = MySQL.scalar.await(SELECT_ACCOUNTS, { charId })
    local accounts = stored and json.decode(stored)
    return accounts and { cash = accounts.money, bank = accounts.bank }
end

function bridge.addOfflineMoney(charId, amount, moneyType)
    local xPlayer = ESX.GetPlayerFromIdentifier(charId)
    if xPlayer then return bridge.addMoney(xPlayer.source, amount, moneyType) end
    if not ACCOUNTS[moneyType] or amount <= 0 then return false end

    local path = ('$.%s'):format(ACCOUNTS[moneyType])
    return MySQL.update.await(ADD_MONEY, { path, path, amount, charId }) > 0
end

function bridge.removeOfflineMoney(charId, amount, moneyType)
    local xPlayer = ESX.GetPlayerFromIdentifier(charId)
    if xPlayer then return bridge.removeMoney(xPlayer.source, amount, moneyType) end
    if not ACCOUNTS[moneyType] or amount <= 0 then return false end

    local path = ('$.%s'):format(ACCOUNTS[moneyType])
    return MySQL.update.await(REMOVE_MONEY, { path, path, amount, charId, path, amount }) > 0
end

function bridge.onPlayerLoaded(cb)
    AddEventHandler('esx:playerLoaded', function(playerId)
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
    AddEventHandler('esx:playerDropped', function(playerId)
        cb(playerId)
    end)
end

return bridge
