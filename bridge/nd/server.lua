-- Server bridge for ND_Core
local shared = require 'bridge.shared'

local ND = exports.ND_Core
local MONEY_TYPES = { cash = true, bank = true }
local STATUS_EVENT = ('%s:bridge:addStatus'):format(GetCurrentResourceName())

local bridge = {}

local function fullName(character)
    return ('%s %s'):format(character.firstname, character.lastname)
end

local function getOnlineCharacter(charId)
    local id = tonumber(charId)
    return id and ND:getPlayers('id', id, true)[1]
end

local function getCharacter(charId)
    local id = tonumber(charId)
    if not id then return end

    local online = getOnlineCharacter(id)
    if online then return online end

    -- fetchCharacter indexes a nil row and throws when the charid does not exist
    local ok, character = pcall(ND.fetchCharacter, ND, id)
    return ok and character or nil
end

function bridge.getPlayers()
    local sources = {}

    for playerId in pairs(ND:getPlayers()) do
        sources[#sources + 1] = playerId
    end

    return sources
end

function bridge.getCharId(source)
    local player = ND:getPlayer(source)
    return player and tostring(player.id)
end

function bridge.getCharName(source)
    local player = ND:getPlayer(source)
    return player and fullName(player)
end

function bridge.getSourceByCharId(charId)
    local player = getOnlineCharacter(charId)
    return player and player.source
end

function bridge.getGroups(source)
    local player = ND:getPlayer(source)
    local groups = {}
    if not player then return groups end

    for name, group in pairs(player.groups) do
        groups[name] = group.rank
    end

    return groups
end

function bridge.hasGroup(source, group, grade)
    return shared.hasGroup(bridge.getGroups(source), group, grade)
end

function bridge.getJob(source)
    local player = ND:getPlayer(source)
    local job = player and player.jobInfo
    if not job then return end

    return {
        name = player.job,
        label = job.label,
        grade = job.rank,
        gradeLabel = job.rankName,
        isBoss = job.isBoss == true,
        onDuty = true,
    }
end

function bridge.setJob(source, job, grade)
    local player = ND:getPlayer(source)
    local group = (ND:getConfig('groups') or {})[job]
    if not player or not group or not (group.ranks and group.ranks[grade]) then return false end

    player.setJob(job, grade)
    return true
end

function bridge.getDutyCount(jobs)
    if type(jobs) == 'string' then jobs = { jobs } end

    local wanted = {}
    for i = 1, #jobs do
        wanted[jobs[i]] = true
    end

    -- getPlayers has no 'job' key: it falls through to metadata.job, which ND never sets
    local count = 0
    for _, player in pairs(ND:getPlayers()) do
        if wanted[player.job] then count += 1 end
    end

    return count
end

function bridge.getMoney(source, moneyType)
    local player = ND:getPlayer(source)
    if not player or not MONEY_TYPES[moneyType] then return 0 end

    return player[moneyType] or 0
end

function bridge.addMoney(source, amount, moneyType, reason)
    local player = ND:getPlayer(source)
    if not player or not MONEY_TYPES[moneyType] then return false end

    return player.addMoney(moneyType, amount, reason) == true
end

function bridge.removeMoney(source, amount, moneyType, reason)
    local player = ND:getPlayer(source)
    if not player or not MONEY_TYPES[moneyType] or player[moneyType] < amount then return false end

    return player.deductMoney(moneyType, amount, reason) == true
end

function bridge.addStatus(source, status, amount)
    if status ~= 'hunger' and status ~= 'thirst' then return false end
    if not ND:getPlayer(source) then return false end

    TriggerClientEvent(STATUS_EVENT, source, status, amount)
    return true
end

function bridge.getCharNameById(charId)
    local character = getCharacter(charId)
    return character and fullName(character)
end

function bridge.getOfflineMoney(charId)
    local character = getCharacter(charId)
    return character and { cash = character.cash, bank = character.bank }
end

function bridge.addOfflineMoney(charId, amount, moneyType)
    local character = getCharacter(charId)
    if not character or not MONEY_TYPES[moneyType] then return false end
    if character.addMoney(moneyType, amount) ~= true then return false end

    if not character.source then
        character.save(moneyType)
    end

    return true
end

function bridge.removeOfflineMoney(charId, amount, moneyType)
    local character = getCharacter(charId)
    if not character or not MONEY_TYPES[moneyType] or character[moneyType] < amount then return false end
    if character.deductMoney(moneyType, amount) ~= true then return false end

    if not character.source then
        character.save(moneyType)
    end

    return true
end

function bridge.onPlayerLoaded(cb)
    AddEventHandler('ND:characterLoaded', function(player)
        cb(player.source)
    end)

    CreateThread(function()
        local players = bridge.getPlayers()
        for i = 1, #players do
            cb(players[i])
        end
    end)
end

function bridge.onPlayerUnloaded(cb)
    AddEventHandler('ND:characterUnloaded', function(playerId)
        cb(playerId)
    end)
end

return bridge
