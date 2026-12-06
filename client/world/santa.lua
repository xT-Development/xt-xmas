-- Santa peds with their chairs, map blips and the target option that opens the Workshop.
local shared = require 'configs.shared'
local nui = require 'client.core.nui'

local santa = {}

local function dress(entity)
    local look = shared.santa.look

    SetPedDefaultComponentVariation(entity)

    for componentId, component in pairs(look.components) do
        SetPedComponentVariation(entity, componentId, component.drawable, component.texture, 0)
    end

    for propId, prop in pairs(look.props) do
        SetPedPropIndex(entity, propId, prop.drawable, prop.texture, true)
    end
end

function santa.create()
    local blip = shared.santa.blip

    for i = 1, #shared.santa.locations do
        local coords = shared.santa.locations[i]

        xtlib.objects.create(('xt-xmas:chair:%d'):format(i), {
            model = shared.santa.chair,
            coords = vec3(coords.x, coords.y, coords.z - 1.0),
            heading = coords.w - 180.0,
            snapToGround = true,
        })

        xtlib.peds.create(('xt-xmas:santa:%d'):format(i), {
            model = shared.santa.look.model,
            coords = vec4(coords.x, coords.y, coords.z - 1.5, coords.w),
            scenario = 'PROP_HUMAN_SEAT_CHAIR_UPRIGHT',
            onSpawn = function(_, entity) dress(entity) end,
            interact = {
                {
                    name = 'xt-xmas:workshop',
                    icon = 'fa-solid fa-gift',
                    label = locale('target.workshop'),
                    distance = 2.0,
                    onSelect = function() nui.open() end,
                },
            },
        })

        xtlib.blips.create(('xt-xmas:santa:%d'):format(i), {
            coords = vec3(coords.x, coords.y, coords.z),
            sprite = blip.sprite,
            color = blip.color,
            scale = blip.scale,
            label = locale('blip.santa'),
        })
    end
end

function santa.destroy()
    for i = 1, #shared.santa.locations do
        xtlib.peds.destroy(('xt-xmas:santa:%d'):format(i))
        xtlib.objects.destroy(('xt-xmas:chair:%d'):format(i))
        xtlib.blips.destroy(('xt-xmas:santa:%d'):format(i))
    end
end

return santa
