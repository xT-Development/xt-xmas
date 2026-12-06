-- Admin callbacks and the admin command; every callback goes through the one admin ace gate below.
local config = require 'configs.server'
local guard = require 'server.core.guard'
local admin = require 'server.admin.admin'
local adminPlaces = require 'server.admin.places'

local function register(name, ms, handler)
    lib.callback.register(('xt-xmas:server:%s'):format(name), function(source, data)
        if not admin.allowed(source) then
            return guard.refuse(source, name, 'error.access_denied')
        end

        if ms and not guard.rate(source, name, ms) then
            return { success = false, error = 'error.too_fast' }
        end

        return handler(source, data)
    end)
end

register('adminGetState', nil, admin.getState)
register('adminSetKarma', 500, admin.setKarma)
register('adminSetWorld', 500, admin.setWorld)
register('adminSetGoal', 500, admin.setGoal)
register('adminStartEvent', 1000, admin.startEvent)
register('adminStopEvent', 1000, admin.stopEvent)

register('adminPlaces', 300, adminPlaces.list)
register('adminAddPlace', 300, adminPlaces.add)
register('adminMovePlace', 300, adminPlaces.move)
register('adminRenamePlace', 300, adminPlaces.rename)
register('adminDeletePlace', 300, adminPlaces.remove)
register('adminRespawnPlace', 300, adminPlaces.respawn)

lib.addCommand(config.adminCommand, { help = locale('command.admin_help') }, function(source)
    if source <= 0 then return end

    if not admin.allowed(source) then
        TriggerClientEvent('xt-xmas:client:notify', source, { key = 'error.access_denied', type = 'error' })
        return
    end

    TriggerClientEvent('xt-xmas:client:openAdmin', source, {})
end)
