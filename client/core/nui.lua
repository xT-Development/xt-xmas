-- The NUI seam for Santa's Workshop and the admin page (focus, messages, rpc), plus the safe server call and notify helpers.
local view

local rpc = {
    getWorkshop = true,
    redeem = true,
    openAdventDoor = true,
    adminGetState = true,
    adminSetKarma = true,
    adminSetWorld = true,
    adminSetGoal = true,
    adminStartEvent = true,
    adminStopEvent = true,
    adminRenamePlace = true,
    adminDeletePlace = true,
    adminRespawnPlace = true,
}

local handlers = {}

local nui = {}

---@param name string
---@param args? any
---@return table
function nui.await(name, args)
    local ok, result = pcall(lib.callback.await, ('xt-xmas:server:%s'):format(name), false, args)

    if not ok then lib.print.warn(('server callback %s failed: %s'):format(name, result)) end
    if not ok or not result then
        return { success = false, error = 'error.failed' }
    end

    return result
end

---@param key string
---@param notifyType? string
---@param args? (string|number)[]
---@param duration? number
function nui.notify(key, notifyType, args, duration)
    lib.notify({
        title = locale('notify.title'),
        description = locale(key, table.unpack(args or {})),
        type = notifyType,
        duration = duration,
    })
end

---@param name string
---@param handler fun(args: any): table
function nui.handle(name, handler)
    handlers[name] = handler
end

local function show(page, action, data)
    if view then return end
    view = page

    data.locales = lib.getLocales()
    SetNuiFocus(true, true)
    SendNUIMessage({ action = action, data = data })
end

function nui.open()
    show('workshop', 'openWorkshop', { tab = 'overview' })
end

---@param at? { tab: string?, kind: string? } where to land; the page keeps its last tab otherwise
function nui.openAdmin(at)
    show('admin', 'openAdmin', { tab = at?.tab, kind = at?.kind })
end

function nui.close()
    if not view then return end
    view = nil

    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'closeWorkshop' })
end

RegisterNUICallback('rpc', function(data, cb)
    local handler = handlers[data.name]

    if handler then
        cb(view == 'admin' and handler(data.args) or { success = false, error = 'error.invalid_request' })
        return
    end

    if not rpc[data.name] then
        cb({ success = false, error = 'error.invalid_request' })
        return
    end

    cb(nui.await(data.name, data.args))
end)

RegisterNUICallback('close', function(_, cb)
    cb({ success = true })
    nui.close()
end)

return nui
