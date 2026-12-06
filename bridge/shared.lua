-- Group checks shared by every framework's bridge
local shared = {}

---@param groups table<string, number>
---@param group string | string[]
---@param grade? number
---@return boolean
function shared.hasGroup(groups, group, grade)
    if type(group) == 'table' then
        for i = 1, #group do
            if shared.hasGroup(groups, group[i], grade) then return true end
        end

        return false
    end

    local playerGrade = groups[group]
    if not playerGrade then return false end

    return not grade or playerGrade >= grade
end

return shared
