if WalletProviders.inventory then
    return
end
local en = not GetConvar("olu_wallet:locale", "en"):match("^zh")
local spots, revision = {}, 0
local model = joaat("prop_cash_pile_01")
local function clear(d)
    if d and d.object then
        DeleteEntity(d.object)
        d.object = nil
    end
end
local function set(id, pos, instance)
    clear(spots[id])
    spots[id] = pos and { pos = pos, instance = instance } or nil
end
RegisterNetEvent("olu_wallet:pocket:ground", function(id, pos, instance)
    if source == 65535 then
        revision = revision + 1
        set(id, pos, instance)
    end
end)
-- Reconcile missed events on join and instance changes without polling empty worlds.
CreateThread(function()
    while true do
        if GlobalState.oluWalletHasCashDrops then
            local rev = revision
            local list = lib.callback.await("olu_wallet:pocket:groundList", false)
            if list and rev == revision then
                local seen = {}
                for _, d in ipairs(list) do
                    seen[d.id] = true
                    if not spots[d.id] then
                        set(d.id, d.pos, d.instance)
                    end
                end
                for id in pairs(spots) do
                    if not seen[id] then
                        set(id, false)
                    end
                end
            end
        else
            for id in pairs(spots) do
                set(id, false)
            end
        end
        Wait(4500)
    end
end)
local nearest
CreateThread(function()
    while true do
        local pos = GetEntityCoords(PlayerPedId())
        local best, distance
        for id, d in pairs(spots) do
            local dist = #(pos - d.pos)
            if LocalPlayer.state.instance == d.instance and dist < 25 then
                if not d.object then
                    RequestModel(model)
                    if HasModelLoaded(model) then
                        local o = CreateObjectNoOffset(model, d.pos.x, d.pos.y, d.pos.z + 0.08, false, false, false)
                        if o ~= 0 then
                            PlaceObjectOnGroundProperly(o)
                            FreezeEntityPosition(o, true)
                            SetEntityCollision(o, false, false)
                            d.object = o
                        end
                        SetModelAsNoLongerNeeded(model)
                    end
                end
                if dist < 1.8 and (not distance or dist < distance) then
                    best, distance = id, dist
                end
            else
                clear(d)
            end
        end
        nearest = best
        Wait(next(spots) and 240 or 650)
    end
end)
CreateThread(function()
    while true do
        if nearest and spots[nearest] and not IsNuiFocused() and IsGameplayCamRendering() then
            BeginTextCommandDisplayHelp("STRING")
            AddTextComponentSubstringPlayerName(en and "~INPUT_CONTEXT~ Pick up cash" or "~INPUT_CONTEXT~ 拾取现金")
            EndTextCommandDisplayHelp(0, false, false, -1)
            if IsControlJustReleased(0, 38) then
                lib.callback.await("olu_wallet:pocket:pickup", false, nearest)
            end
            Wait(0)
        else
            Wait(180)
        end
    end
end)
AddEventHandler("onResourceStop", function(name)
    if name == GetCurrentResourceName() then
        for _, d in pairs(spots) do
            clear(d)
        end
    end
end)
RegisterCommand("wallet", function()
    if IsNuiFocused() or exports.olu_wallet:isViewingWallet() then
        return
    end
    local rows = WalletClientItems:GetPlayerItems()
    local options = {}
    local money = 0
    for _, v in pairs(rows) do
        local kind = WalletAtelier.items[v.name]
        if v.name == "money" then
            money = money + v.count
        else
            options[#options + 1] = {
                value = tostring(v.slot),
                label = (kind and WalletAtelier.styles[kind].label or v.label) .. " · #" .. v.slot,
            }
        end
    end
    if #options == 0 then
        lib.notify({
            description = (
                en and "Pocket: $%d · No wallet or documents" or "随身现金 $%d · 未携带钱包或证件"
            ):format(money),
        })
        return
    end
    local pick = lib.inputDialog(
        (en and "Pocket · $%d" or "随身物品 · $%d"):format(money),
        { { type = "select", label = en and "Item" or "物品", options = options, required = true, default = options[1].value } }
    )
    if not pick then
        return
    end
    local slot = tonumber(pick[1])
    for _, v in pairs(rows) do
        if v.slot == slot then
            local k = WalletAtelier.items[v.name]
            if v.name==WalletCredentialDesk.reader then TriggerEvent("olu_wallet:reader:pocket")
            elseif k then
                TriggerEvent("olu_wallet:pocket:open", k, slot)
            else
                lib.callback.await("olu_wallet:pocket:read", false, slot)
            end
            return
        end
    end
end, false)
