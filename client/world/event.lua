-- The snowball fight on the map: a blip and its zone while the server runs one.
local shared = require 'configs.shared'

local BLIP = 'xt-xmas:event'
local style = shared.eventBlip or {}
local area

local event = {}

function event.hide()
    if area then
        RemoveBlip(area)
        area = nil
    end

    xtlib.blips.destroy(BLIP)
end

---@param zone? { name: string, coords: vector3, radius: number }
function event.show(zone)
    event.hide()
    if not zone then return end

    local c = zone.coords
    area = AddBlipForRadius(c.x, c.y, c.z, zone.radius + 0.0)
    SetBlipColour(area, style.color or 1)
    SetBlipAlpha(area, 90)

    xtlib.blips.create(BLIP, {
        coords = vec3(c.x, c.y, c.z),
        sprite = style.sprite or 408,
        color = style.color or 1,
        scale = style.scale or 0.9,
        shortRange = false,
        label = locale('blip.event'),
    })
end

return event
