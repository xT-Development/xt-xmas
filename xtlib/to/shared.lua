-- xtlib.to: turns values from outside a resource (payloads, NUI, saved files, configs) into the type the code wants, or nil

-- the map with room for custom islands, interiors under it and builds in the sky
local MAP_XY, MAP_Z_LOW, MAP_Z_HIGH = 10000.0, -500.0, 3000.0

xtlib = xtlib or {}

---@class XtlibTo
local to = {}
xtlib.to = to

-- every miss returns an explicit nil: a bare `return` passes no value at all, and some builtins reject that

---A number or numeric string as a finite number in range.
---@param value any
---@param min? number
---@param max? number
---@return number?
function to.number(value, min, max)
    local n = tonumber(value)

    -- NaN and infinity would slip past the range check below
    if not n or n ~= n or math.abs(n) == math.huge then return nil end
    if (min and n < min) or (max and n > max) then return nil end

    return n
end

---A whole number (`3`, `3.0` or `'3'`) as an integer in range.
---@param value any
---@param min? integer
---@param max? integer
---@return integer?
function to.int(value, min, max)
    local n = to.number(value, min, max)

    return n and math.tointeger(n) or nil
end

---A vector or an `{ x, y, z, w? }` table on the map, as a vector3, or a vector4 when `heading` is set. A missing
---heading is 0 and a heading is kept within 0-360. Components are floats, so the result is safe to pass to natives.
---@param value any
---@param heading? boolean
---@return vector3|vector4|nil
function to.coords(value, heading)
    local kind = type(value)
    if kind ~= 'table' and kind ~= 'vector3' and kind ~= 'vector4' then return nil end

    local x, y = to.number(value.x, -MAP_XY, MAP_XY), to.number(value.y, -MAP_XY, MAP_XY)
    local z = to.number(value.z, MAP_Z_LOW, MAP_Z_HIGH)
    if not (x and y and z) then return nil end
    if not heading then return vec3(x, y, z) end

    local w = 0.0

    -- a vector3 has no .w, and reading one throws
    if kind ~= 'vector3' and value.w ~= nil then
        w = to.number(value.w)
        if not w then return nil end
    end

    return vec4(x, y, z, w % 360)
end

---A model name: letters, digits and underscores, at most 64 long. Doesn't check the model exists.
---@param value any
---@return string?
function to.model(value)
    if type(value) == 'string' and #value <= 64 and value:find('^[%w_]+$') then return value end

    return nil
end

---One line of text for display: control characters become spaces, the ends are trimmed, and the result must be 1 to
---`max` characters of valid UTF-8.
---@param value any
---@param max integer
---@return string?
function to.text(value, max)
    -- no UTF-8 character is longer than 4 bytes, so this skips the work on an oversized string
    if type(value) ~= 'string' or #value > max * 4 then return nil end

    local text = value:gsub('%c', ' '):match('^%s*(.-)%s*$')
    local length = utf8.len(text)
    if not length or length < 1 or length > max then return nil end

    return text
end
