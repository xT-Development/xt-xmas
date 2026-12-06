-- Client bridge for ND_Core
local shared = require 'bridge.shared'

local ND = exports.ND_Core
local STATUS_EVENT = ('%s:bridge:addStatus'):format(GetCurrentResourceName())

-- ND never clears its client player on unload, so track it here
local loaded = ND:getPlayer() ~= nil

local bridge = {}

RegisterNetEvent('ND:characterLoaded', function() loaded = true end)
RegisterNetEvent('ND:characterUnloaded', function() loaded = false end)

RegisterNetEvent(STATUS_EVENT, function(status, amount)
    if GetInvokingResource() then return end
    exports.ND_Status:changeStatus(status, amount)
end)

local function groupsOf(character)
    local groups = {}

    for name, group in pairs(character.groups) do
        groups[name] = group.rank
    end

    return groups
end

local function getPlayer()
    return loaded and ND:getPlayer() or nil
end

function bridge.isLoaded()
    return loaded
end

function bridge.getCharId()
    local player = getPlayer()
    return player and tostring(player.id)
end

function bridge.getCharName()
    local player = getPlayer()
    return player and ('%s %s'):format(player.firstname, player.lastname)
end

function bridge.getGroups()
    local player = getPlayer()
    return player and groupsOf(player) or {}
end

function bridge.hasGroup(group, grade)
    return shared.hasGroup(bridge.getGroups(), group, grade)
end

function bridge.getJob()
    local player = getPlayer()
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

function bridge.onPlayerLoaded(cb)
    RegisterNetEvent('ND:characterLoaded', function() cb() end)
    if bridge.isLoaded() then CreateThread(function() cb() end) end
end

function bridge.onPlayerUnloaded(cb)
    RegisterNetEvent('ND:characterUnloaded', function() cb() end)
end

function bridge.onGroupsChanged(cb)
    RegisterNetEvent('ND:updateCharacter', function(character, key)
        if key ~= 'groups' and key ~= 'job' then return end
        cb(groupsOf(character))
    end)
end

return bridge
