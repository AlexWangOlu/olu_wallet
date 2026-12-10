local generation, focus = 0, false
local zh = GetConvar("olu_wallet:locale", "en"):find("^zh")
local function T(a, b)
    return zh and b or a
end
local function close()
    generation = generation + 1
    WalletHints.show("credential",nil)
    if focus then
        SetNuiFocus(false, false)
        focus = false
    end
    SendNUIMessage({ credential = false })
end
local function people()
    local o = {}
    for _, v in ipairs(lib.getNearbyPlayers(GetEntityCoords(PlayerPedId()), 2.5, false)) do
        o[#o + 1] = { value = tostring(GetPlayerServerId(v.id)), label = GetPlayerName(v.id) }
    end
    return o
end
RegisterNetEvent("olu_wallet:inspect:read", function(r, self)
    if source ~= 65535 or type(r) ~= "table" then
        return
    end
    close()
    local id = generation
    if self and r.kind ~= "social" and not r.portrait then
        r.portrait = WalletPortrait.read(PlayerPedId())
    end
    if generation ~= id then
        return
    end
    focus = true
    WalletHints.show("credential","card","exitUI")
    SetNuiFocus(true, true)
    SendNUIMessage({ credential = { record = r, own = true, labels={flip=WalletL("card_flip"),show=WalletL("card_present"),exit=WalletL("card_stow")}, zh = zh ~= nil } })
    SetTimeout(44000, function()
        if id == generation then
            close()
        end
    end)
end)
RegisterNetEvent("olu_wallet:credential:shown", function(r)
    if source ~= 65535 or IsNuiFocused() or exports.olu_wallet:isViewingWallet() then
        return
    end
    close()
    local id = generation
    SendNUIMessage({ credential = { record = r, zh = zh ~= nil } })
    SetTimeout(6500, function()
        if id == generation then
            close()
        end
    end)
end)
RegisterNUICallback("credentialAction", function(b, cb)
    cb(true)
    if not focus then
        return
    end
    close()
    if b.op ~= "show" then
        return
    end
    local p = people()
    if #p == 0 then
        return lib.notify({ description = T("Nobody within reach.", "附近没有玩家。") })
    end
    local v = lib.inputDialog(
        T("Present to", "向谁出示"),
        { { type = "select", label = T("Person", "人员"), options = p, default = p[1].value, required = true } }
    )
    if v and not lib.callback.await("olu_wallet:credential:show", false, tonumber(v[1])) then
        lib.notify({ description = T("Card or recipient unavailable.", "卡片或接收人已变更。") })
    end
end)
RegisterCommand("idgive", function()
    if IsNuiFocused() then
        return
    end
    local p = people()
    if #p == 0 then
        return lib.notify({ description = T("Nobody within reach.", "附近没有玩家。") })
    end
    local opts = {}
    for _, v in ipairs(lib.callback.await("olu_wallet:credential:list", false) or {}) do
        opts[#opts + 1] = { value = tostring(v.slot), label = WalletStudio.kinds[v.kind].label .. " · #" .. v.slot }
    end
    if #opts == 0 then
        return lib.notify({ description = T("Withdraw a document first.", "请先把证件从钱包取出。") })
    end
    local v = lib.inputDialog(
        T("Hand over document", "递交证件"),
        {
            { type = "select", label = T("Document", "证件"), options = opts, default = opts[1].value, required = true },
            { type = "select", label = T("Recipient", "接收人"), options = p, default = p[1].value, required = true },
        }
    )
    if v then
        local done = lib.callback.await("olu_wallet:credential:give", false, tonumber(v[1]), tonumber(v[2]))
        lib.notify({
            description = done and T("Document handed over.", "证件已递交。")
                or T("Handoff cancelled.", "递交未完成。"),
        })
    end
end, false)
AddEventHandler("onResourceStop", function(r)
    if r == GetCurrentResourceName() then
        close()
    end
end)
AddEventHandler("QBCore:Client:OnPlayerUnload", close)
RegisterNetEvent("esx:onPlayerLogout", close)
