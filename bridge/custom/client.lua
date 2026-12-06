-- Client bridge stubs an owner fills in for an unsupported framework; the annotations are the contract
local shared = require 'bridge.shared'

local bridge = {}

---@return boolean
function bridge.isLoaded()
    return false
end

---@return string?
function bridge.getCharId()
    return nil
end

---@return string?
function bridge.getCharName()
    return nil
end

---@return table<string, number> group name to grade, jobs and gangs together
function bridge.getGroups()
    return {}
end

---@param group string | string[]
---@param grade? number minimum grade
---@return boolean
function bridge.hasGroup(group, grade)
    return shared.hasGroup(bridge.getGroups(), group, grade)
end

---@return BridgeJob?
function bridge.getJob()
    return nil
end

---@param cb fun() also called right away when a character is already loaded
function bridge.onPlayerLoaded(cb)
end

---@param cb fun()
function bridge.onPlayerUnloaded(cb)
end

---@param cb fun(groups: table<string, number>)
function bridge.onGroupsChanged(cb)
end

return bridge
