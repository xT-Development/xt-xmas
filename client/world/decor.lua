-- Decorations from the server's placed list, switched on and off by the server's world state.
local decorOn = false
local placed = {}
local created = {}

local decor = {}

local function rebuild()
    for i = 1, #created do
        xtlib.objects.destroy(created[i])
    end

    created = {}
    if not decorOn then return end

    for _, decoration in ipairs(placed) do
        local id, c = ('xt-xmas:decor:%d'):format(decoration.id), decoration.coords
        created[#created + 1] = id
        xtlib.objects.create(id, { model = decoration.model, coords = vec4(c.x, c.y, c.z, c.w) })
    end
end

---@param list? { id: integer, model: string, coords: vector4 }[]
function decor.setPlaces(list)
    placed = list or {}
    rebuild()
end

---@param world? { decor: boolean }
function decor.apply(world)
    local on = world?.decor == true
    if on == decorOn then return end

    decorOn = on
    rebuild()
end

function decor.destroy()
    decor.apply()
end

return decor
