-- Christmas trees from the server's placed list, and the once-a-day gift search under them.
local config = require 'configs.client'
local nui = require 'client.core.nui'

local searching = false
local created = {}
local minSeconds, maxSeconds = config.searchSeconds?.min, config.searchSeconds?.max

if math.type(minSeconds) ~= 'integer' or math.type(maxSeconds) ~= 'integer' or minSeconds < 1 or minSeconds > maxSeconds then
    lib.print.warn('configs.client searchSeconds must be integers with 1 <= min <= max, using 5 and 10')
    minSeconds, maxSeconds = 5, 10
end

local trees = {}

local function search(treeId)
    if searching or lib.progressActive() then return end
    searching = true

    lib.playAnim(cache.ped, 'amb@medic@standing@kneel@base', 'base', 8.0, -8.0, -1, 1, 0, false, 0, false)

    local completed = lib.progressBar({
        duration = math.random(minSeconds, maxSeconds) * 1000,
        label = locale('progress.tree'),
        useWhileDead = false,
        canCancel = false,
        disable = { car = true },
        anim = { dict = 'missexile3', clip = 'ex03_dingy_search_case_a_michael' },
    })

    ClearPedTasks(cache.ped)

    if completed then
        local result = nui.await('searchTree', treeId)

        if not result.success then
            nui.notify(result.error, 'error')
        else
            if #result.items > 0 then nui.notify('notify.tree_gift', 'success') end
            if result.coal > 0 then nui.notify('notify.tree_coal', 'inform') end
            if #result.items == 0 and result.coal == 0 then nui.notify('notify.tree_empty', 'inform') end
        end
    end

    searching = false
end

---@param list? { id: integer, model: string, coords: vector4 }[]
function trees.create(list)
    trees.destroy()

    for _, tree in ipairs(list or {}) do
        local id, c = ('xt-xmas:tree:%d'):format(tree.id), tree.coords
        created[#created + 1] = id

        xtlib.objects.create(id, {
            model = tree.model,
            coords = vec4(c.x, c.y, c.z, c.w),
            snapToGround = true,
            interact = {
                {
                    name = 'xt-xmas:tree',
                    icon = 'fa-solid fa-tree',
                    label = locale('target.tree'),
                    distance = 2.0,
                    onSelect = function() search(tree.id) end,
                },
            },
        })
    end
end

function trees.destroy()
    for i = 1, #created do
        xtlib.objects.destroy(created[i])
    end

    created = {}
end

return trees
