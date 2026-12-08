-- Narrow client adapters for the optional target, dialogs, streaming and item selection.
WalletTarget = WalletProviders.target and exports.ox_target or {}
local nearby = {}
if WalletProviders.targetName == "qb" then
    local labels = {}
    function WalletTarget:addLocalEntity(entity, options)
        local o = options[1]
        labels[entity] = o.label
        exports["qb-target"]:AddTargetEntity(
            entity,
            { distance = o.distance, options = {
                { label = o.label, icon = o.icon, canInteract = o.canInteract, action = o.onSelect },
            } }
        )
    end
    function WalletTarget:removeLocalEntity(entity)
        local label = labels[entity]
        labels[entity] = nil
        if label and DoesEntityExist(entity) and GetResourceState("qb-target") == "started" then
            exports["qb-target"]:RemoveTargetEntity(entity, label)
        end
    end
elseif not WalletProviders.target then
    function WalletTarget:addLocalEntity(entity, options)
        nearby[entity] = options[1]
    end
    function WalletTarget:removeLocalEntity(entity)
        nearby[entity] = nil
    end
    CreateThread(function()
        while true do
            local wait = 400
            local p = GetEntityCoords(PlayerPedId())
            local best, dist
            if not IsNuiFocused() and IsGameplayCamRendering() then
                for e, o in pairs(nearby) do
                    if DoesEntityExist(e) then
                        local d = #(p - GetEntityCoords(e))
                        if d < o.distance and (not dist or d < dist) and (not o.canInteract or o.canInteract(e)) then
                            best, dist = o, d
                        end
                    end
                end
            end
            if best then
                wait = 0
                BeginTextCommandDisplayHelp("STRING")
                AddTextComponentSubstringPlayerName("~INPUT_CONTEXT~ " .. best.label)
                EndTextCommandDisplayHelp(0, false, false, -1)
                if IsControlJustReleased(0, 38) then
                    best.onSelect()
                end
            end
            Wait(wait)
        end
    end)
end
WalletClientItems = WalletProviders.inventory and exports.ox_inventory or {}
if not WalletProviders.inventory then
    function WalletClientItems:GetPlayerItems()
        local indexed = {}
        for _, it in pairs(lib.callback.await("olu_wallet:pocket:list", false) or {}) do
            indexed[it.slot] = it
        end
        return indexed
    end
    function WalletClientItems:Search(_, name)
        local count = 0
        for _, v in pairs(self:GetPlayerItems()) do
            if v.name == name then
                count = count + v.count
            end
        end
        return count
    end
    function WalletClientItems:closeInventory() end
    RegisterNetEvent("olu_wallet:pocket:changed", function()
        if WalletFlow then
            WalletFlow.version = WalletFlow.version + 1
        end
    end)
end
RegisterNetEvent("olu_wallet:notice", function(data)
    if source == 65535 then
        lib.notify(data)
    end
end)
if WalletProviders.utility then
    return
end
local pts = {}
lib.points = {
    new = function(opt)
        pts[opt] = true
        function opt:remove()
            pts[self] = nil
        end
        return opt
    end,
}
CreateThread(function()
    while true do
        local pos = GetEntityCoords(PlayerPedId())
        for p in pairs(pts) do
            local inside = #(p.coords - pos) < p.distance
            if inside ~= not not p.inside then
                p.inside = inside
                if inside then
                    p:onEnter()
                else
                    p:onExit()
                end
            end
        end
        Wait(280)
    end
end)
local function stream(id, timeout, request, has)
    request(id)
    local deadline = GetGameTimer() + (timeout or 4000)
    while not has(id) do
        if GetGameTimer() > deadline then
            error("asset unavailable")
        end
        Wait(0)
    end
    return id
end
lib.requestModel = function(id, ms)
    if type(id) == "string" then
        id = joaat(id)
    end
    return stream(id, ms, RequestModel, HasModelLoaded)
end
lib.requestAnimDict = function(id, ms)
    return stream(id, ms, RequestAnimDict, HasAnimDictLoaded)
end
lib.getNearbyPlayers = function(pos, range)
    local out = {}
    for _, i in ipairs(GetActivePlayers()) do
        if i ~= PlayerId() and #(GetEntityCoords(GetPlayerPed(i)) - pos) <= range then
            out[#out + 1] = { id = i }
        end
    end
    return out
end
lib.notify = function(d)
    BeginTextCommandThefeedPost("STRING")
    AddTextComponentSubstringPlayerName(d.description or "")
    EndTextCommandThefeedPostTicker(false, false)
end
local hint
lib.isTextUIOpen = function()
    return hint ~= nil, hint
end
lib.showTextUI = function(t)
    hint = t
    SendNUIMessage({ walletHint = t })
end
lib.hideTextUI = function()
    hint = nil
    SendNUIMessage({ walletHint = false })
end
local form, seq, contexts = nil, 0, {}
local function finish(value)
    if not form then
        return
    end
    local f = form
    form = nil
    SendNUIMessage({ walletForm = false })
    SetNuiFocus(f.was, f.was)
    f.promise:resolve(value or false)
end
local function open(title, fields, card)
    if form then
        return
    end
    seq = seq + 1
    local f = { id = seq, promise = promise.new(), was = IsNuiFocused() }
    form = f
    SetNuiFocus(true, true)
    SendNUIMessage({ walletForm = {
        id = seq,
        title = title,
        fields = fields,
        card = card,
        lang = GetConvar("olu_wallet:locale", "en"),
    } })
    local v = Citizen.Await(f.promise)
    return v or nil
end
lib.inputDialog = open
lib.closeInputDialog = function()
    finish()
end
lib.registerContext = function(c)
    contexts[c.id] = c
end
lib.showContext = function(id)
    local c = contexts[id]
    if c then
        open(c.title, c.options, true)
    end
end
RegisterNUICallback("walletFormResult", function(b, cb)
    if form and form.id == b.id then
        finish(type(b.values) == "table" and b.values or false)
    end
    cb(true)
end)
AddEventHandler("onResourceStop", function(r)
    if r == GetCurrentResourceName() then
        finish()
    end
end)
