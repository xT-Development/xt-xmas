-- Client bridge for Qbox (qbx_core)
local shared = require 'bridge.shared'

local qbx = exports.qbx_core

local loaded = LocalPlayer.state.isLoggedIn == true

local bridge = {}

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function() loaded = true end)
RegisterNetEvent('QBCore:Client:OnPlayerUnload', function() loaded = false end)

local function getPlayerData()
    return loaded and qbx:GetPlayerData() or nil
end

function bridge.isLoaded()
    return loaded
end

function bridge.getCharId()
    local data = getPlayerData()
    return data and data.citizenid
end

function bridge.getCharName()
    local data = getPlayerData()
    return data and ('%s %s'):format(data.charinfo.firstname, data.charinfo.lastname)
end

function bridge.getGroups()
    local data = getPlayerData()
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
        grade = job.grade.level,
        gradeLabel = job.grade.name,
        isBoss = job.isboss == true,
        onDuty = job.onduty == true,
    }
end

function bridge.onPlayerLoaded(cb)
    RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function() cb() end)
    if loaded then CreateThread(function() cb() end) end
end

function bridge.onPlayerUnloaded(cb)
    RegisterNetEvent('QBCore:Client:OnPlayerUnload', function() cb() end)
end

function bridge.onGroupsChanged(cb)
    RegisterNetEvent('qbx_core:client:onGroupUpdate', function(name, grade)
        local groups = bridge.getGroups()
        groups[name] = grade
        cb(groups)
    end)
end

return bridge
