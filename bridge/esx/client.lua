-- Client bridge for ESX (es_extended)
local shared = require 'bridge.shared'

local ESX = exports.es_extended:getSharedObject()

local loaded = ESX.IsPlayerLoaded() == true

local bridge = {}

RegisterNetEvent('esx:playerLoaded', function() loaded = true end)
RegisterNetEvent('esx:onPlayerLogout', function() loaded = false end)

local function getPlayerData()
    return loaded and ESX.GetPlayerData() or nil
end

function bridge.isLoaded()
    return loaded
end

function bridge.getCharId()
    local data = getPlayerData()
    return data and data.identifier
end

function bridge.getCharName()
    local data = getPlayerData()
    if not data then return end

    return data.firstName and ('%s %s'):format(data.firstName, data.lastName) or data.name
end

function bridge.getGroups()
    local data = getPlayerData()
    return data and { [data.job.name] = data.job.grade } or {}
end

function bridge.hasGroup(group, grade)
    return shared.hasGroup(bridge.getGroups(), group, grade)
end

function bridge.getJob()
    local data = getPlayerData()
    if not data then return end

    local job = data.job
    return {
        name = job.name,
        label = job.label,
        grade = job.grade,
        gradeLabel = job.grade_label,
        isBoss = job.grade_name == 'boss',
        onDuty = job.onDuty ~= false,
    }
end

function bridge.onPlayerLoaded(cb)
    RegisterNetEvent('esx:playerLoaded', function() cb() end)
    if loaded then CreateThread(function() cb() end) end
end

function bridge.onPlayerUnloaded(cb)
    RegisterNetEvent('esx:onPlayerLogout', function() cb() end)
end

function bridge.onGroupsChanged(cb)
    RegisterNetEvent('esx:setJob', function(job)
        cb({ [job.name] = job.grade })
    end)
end

return bridge
