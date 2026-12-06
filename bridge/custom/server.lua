-- Server bridge stubs an owner fills in for an unsupported framework; the annotations are the contract
local shared = require 'bridge.shared'

local bridge = {}

---@alias BridgeMoneyType 'cash' | 'bank'
---@alias BridgeStatus 'stress' | 'hunger' | 'thirst'

---@class BridgeJob
---@field name string
---@field label string
---@field grade number
---@field gradeLabel string
---@field isBoss boolean
---@field onDuty boolean true on frameworks without a duty system

---@return number[] sources of every player with a character loaded
function bridge.getPlayers()
    return {}
end

---@param source number
---@return string?
function bridge.getCharId(source)
    return nil
end

---@param source number
---@return string?
function bridge.getCharName(source)
    return nil
end

---@param charId string
---@return number?
function bridge.getSourceByCharId(charId)
    return nil
end

---@param source number
---@return table<string, number> group name to grade, jobs and gangs together
function bridge.getGroups(source)
    return {}
end

---@param source number
---@param group string | string[]
---@param grade? number minimum grade
---@return boolean
function bridge.hasGroup(source, group, grade)
    return shared.hasGroup(bridge.getGroups(source), group, grade)
end

---@param source number
---@return BridgeJob?
function bridge.getJob(source)
    return nil
end

---@param source number
---@param job string
---@param grade number
---@return boolean
function bridge.setJob(source, job, grade)
    return false
end

---@param jobs string | string[]
---@return number
function bridge.getDutyCount(jobs)
    return 0
end

---@param source number
---@param moneyType BridgeMoneyType
---@return number
function bridge.getMoney(source, moneyType)
    return 0
end

---@param source number
---@param amount number
---@param moneyType BridgeMoneyType
---@param reason? string
---@return boolean
function bridge.addMoney(source, amount, moneyType, reason)
    return false
end

---@param source number
---@param amount number
---@param moneyType BridgeMoneyType
---@param reason? string
---@return boolean false when the player cannot afford it
function bridge.removeMoney(source, amount, moneyType, reason)
    return false
end

---@param source number
---@param status BridgeStatus
---@param amount number 0-100 scale; positive raises the value, hunger and thirst are 100 when full
---@return boolean
function bridge.addStatus(source, status, amount)
    return false
end

---@param charId string online or offline character
---@return string?
function bridge.getCharNameById(charId)
    return nil
end

---@param charId string online or offline character
---@return { cash: number?, bank: number }?
function bridge.getOfflineMoney(charId)
    return nil
end

---@param charId string online or offline character
---@param amount number
---@param moneyType BridgeMoneyType
---@return boolean
function bridge.addOfflineMoney(charId, amount, moneyType)
    return false
end

---@param charId string online or offline character
---@param amount number
---@param moneyType BridgeMoneyType
---@return boolean false when the character cannot afford it
function bridge.removeOfflineMoney(charId, amount, moneyType)
    return false
end

---@param cb fun(source: number) also called for players already loaded when registered
function bridge.onPlayerLoaded(cb)
end

---@param cb fun(source: number) called on logout and on disconnect
function bridge.onPlayerUnloaded(cb)
end

return bridge
