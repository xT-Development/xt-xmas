-- Client bridge for ox_core
local shared = require 'bridge.shared'

local Ox = require '@ox_core.lib.init'
local player = Ox.GetPlayer()

local bridge = {}

function bridge.isLoaded()
    return player.charId ~= nil
end

function bridge.getCharId()
    return player.stateId
end

function bridge.getCharName()
    return player.charId and player.get('name') or nil
end

function bridge.getGroups()
    return player.charId and player.getGroups() or {}
end

function bridge.hasGroup(group, grade)
    return shared.hasGroup(bridge.getGroups(), group, grade)
end

function bridge.getJob()
    if not player.charId then return end

    local activeGroup = player.get('activeGroup')
    local name = activeGroup or player.getGroupByType('job')
    if not name then return end

    local grade = player.getGroup(name)
    local group = Ox.GetGroup(name)
    local role = group and group.accountRoles and group.accountRoles[tostring(grade)]

    return {
        name = name,
        label = group and group.label or name,
        grade = grade,
        gradeLabel = group and group.grades[grade] or tostring(grade),
        isBoss = role == 'owner' or role == 'manager',
        onDuty = activeGroup == name,
    }
end

function bridge.onPlayerLoaded(cb)
    AddEventHandler('ox:playerLoaded', function() cb() end)
    if bridge.isLoaded() then CreateThread(function() cb() end) end
end

function bridge.onPlayerUnloaded(cb)
    AddEventHandler('ox:playerLogout', function() cb() end)
end

function bridge.onGroupsChanged(cb)
    RegisterNetEvent('ox:setGroup', function(name, grade)
        local groups = bridge.getGroups()
        groups[name] = grade
        cb(groups)
    end)
end

return bridge
