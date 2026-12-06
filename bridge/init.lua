-- Detects the running framework and returns its bridge for this side
local FRAMEWORKS = {
    { resource = 'ND_Core', key = 'nd' },
    { resource = 'qbx_core', key = 'qbx' },
    { resource = 'es_extended', key = 'esx' },
    { resource = 'ox_core', key = 'ox' },
}

local function detect()
    local forced = GetConvar('xt_framework', '')
    if forced ~= '' then return forced end

    for i = 1, #FRAMEWORKS do
        local state = GetResourceState(FRAMEWORKS[i].resource)
        if state == 'started' or state == 'starting' then return FRAMEWORKS[i].key end
    end

    for i = 1, #FRAMEWORKS do
        if GetResourceState(FRAMEWORKS[i].resource) ~= 'missing' then return FRAMEWORKS[i].key end
    end

    lib.print.warn('no supported framework found, using bridge/custom')
    return 'custom'
end

local framework = detect()
local bridge = require(('bridge.%s.%s'):format(framework, lib.context))
bridge.framework = framework

return bridge
