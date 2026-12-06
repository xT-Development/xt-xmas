-- Server bridge for Qbox (qbx_core)
local shared = require 'bridge.shared'

local qbx = exports.qbx_core
local MONEY_TYPES = { cash = true, bank = true }

local SELECT_CHARINFO = 'SELECT charinfo FROM players WHERE citizenid = ?'
local SELECT_MONEY = 'SELECT money FROM players WHERE citizenid = ?'
local ADD_MONEY = [[
    UPDATE players SET money = JSON_SET(money, ?, JSON_EXTRACT(money, ?) + ?)
    WHERE citizenid = ?
]]
local REMOVE_MONEY = [[
    UPDATE players SET money = JSON_SET(money, ?, JSON_EXTRACT(money, ?) - ?)
    WHERE citizenid = ? AND JSON_EXTRACT(money, ?) >= ?
]]

local bridge = {}

local function fullName(charinfo)
    return ('%s %s'):format(charinfo.firstname, charinfo.lastname)
end

local function getPlayerData(source)
    local player = qbx:GetPlayer(source)
    return player and player.PlayerData
end

function bridge.getPlayers()
    local players = qbx:GetPlayersData()
    local sources = {}

    for i = 1, #players do
        sources[i] = players[i].source
    end

    return sources
end

function bridge.getCharId(source)
    local data = getPlayerData(source)
    return data and data.citizenid
end

function bridge.getCharName(source)
    local data = getPlayerData(source)
    return data and fullName(data.charinfo)
end

function bridge.getSourceByCharId(charId)
    local player = qbx:GetPlayerByCitizenId(charId)
    return player and player.PlayerData.source
end

function bridge.getGroups(source)
    local data = getPlayerData(source)
    local groups = {}
    if not data then return groups end

    for name, grade in pairs(data.jobs) do
        groups[name] = grade
    end

    for name, grade in pairs(data.gangs) do
        groups[name] = grade
    end

    return groups
end

function bridge.hasGroup(source, group, grade)
    return shared.hasGroup(bridge.getGroups(source), group, grade)
end

function bridge.getJob(source)
    local data = getPlayerData(source)
    if not data then return end

    local job = data.job
    return {
        name = job.name,
        label = job.label,
        grade = job.grade.level,
        gradeLabel = job.grade.name,
        isBoss = job.isboss == true,
        onDuty = job.onduty == true,
    }
end

function bridge.setJob(source, job, grade)
    return qbx:SetJob(source, job, grade) == true
end

function bridge.getDutyCount(jobs)
    if type(jobs) == 'string' then jobs = { jobs } end

    local count = 0
    for i = 1, #jobs do
        count += qbx:GetDutyCountJob(jobs[i])
    end

    return count
end

function bridge.getMoney(source, moneyType)
    return qbx:GetMoney(source, moneyType) or 0
end

function bridge.addMoney(source, amount, moneyType, reason)
    return qbx:AddMoney(source, moneyType, amount, reason) == true
end

function bridge.removeMoney(source, amount, moneyType, reason)
    if bridge.getMoney(source, moneyType) < amount then return false end

    return qbx:RemoveMoney(source, moneyType, amount, reason) == true
end

function bridge.addStatus(source, status, amount)
    local current = qbx:GetMetadata(source, status)
    if type(current) ~= 'number' then return false end

    qbx:SetMetadata(source, status, math.max(0, math.min(100, current + amount)))
    return true
end

function bridge.getCharNameById(charId)
    local player = qbx:GetPlayerByCitizenId(charId)
    if player then return fullName(player.PlayerData.charinfo) end

    local charinfo = MySQL.scalar.await(SELECT_CHARINFO, { charId })
    return charinfo and fullName(json.decode(charinfo))
end

function bridge.getOfflineMoney(charId)
    local player = qbx:GetPlayerByCitizenId(charId)
    local money = player and player.PlayerData.money

    if not money then
        local stored = MySQL.scalar.await(SELECT_MONEY, { charId })
        money = stored and json.decode(stored)
    end

    return money and { cash = money.cash, bank = money.bank }
end

function bridge.addOfflineMoney(charId, amount, moneyType)
    local player = qbx:GetPlayerByCitizenId(charId)
    if player then return bridge.addMoney(player.PlayerData.source, amount, moneyType) end
    if not MONEY_TYPES[moneyType] or amount <= 0 then return false end

    local path = ('$.%s'):format(moneyType)
    return MySQL.update.await(ADD_MONEY, { path, path, amount, charId }) > 0
end

function bridge.removeOfflineMoney(charId, amount, moneyType)
    local player = qbx:GetPlayerByCitizenId(charId)
    if player then return bridge.removeMoney(player.PlayerData.source, amount, moneyType) end
    if not MONEY_TYPES[moneyType] or amount <= 0 then return false end

    local path = ('$.%s'):format(moneyType)
    return MySQL.update.await(REMOVE_MONEY, { path, path, amount, charId, path, amount }) > 0
end

function bridge.onPlayerLoaded(cb)
    AddEventHandler('QBCore:Server:PlayerLoaded', function(player)
        cb(player.PlayerData.source)
    end)

    CreateThread(function()
        local players = bridge.getPlayers()
        for i = 1, #players do
            cb(players[i])
        end
    end)
end

function bridge.onPlayerUnloaded(cb)
    AddEventHandler('QBCore:Server:OnPlayerUnload', function(playerId)
        cb(playerId)
    end)

    AddEventHandler('playerDropped', function()
        local playerId = source
        if Player(playerId).state.isLoggedIn then cb(playerId) end
    end)
end

return bridge
