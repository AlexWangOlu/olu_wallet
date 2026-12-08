-- Re-read the actual item address at presentation time, including cards packed in wallets.
local holding, offers, last = {}, {}, {}
WalletPresentation = {}
function WalletPresentation.read(src, address)
    holding[src] = { address = address, untilMs = GetGameTimer() + 45000 }
end
local function nearby(a, b)
    if
        math.type(b) ~= "integer"
        or a == b
        or not GetPlayerName(b)
        or GetPlayerRoutingBucket(a) ~= GetPlayerRoutingBucket(b)
        or Player(a).state.instance ~= Player(b).state.instance
    then
        return false
    end
    local p, q = GetPlayerPed(a), GetPlayerPed(b)
    return p ~= 0
        and q ~= 0
        and GetEntityHealth(p) > 0
        and GetEntityHealth(q) > 0
        and #(GetEntityCoords(p) - GetEntityCoords(q)) <= 2.5
end
lib.callback.register("olu_wallet:credential:show", function(src, target)
    local s = holding[src]
    holding[src] = nil
    if not s or s.untilMs < GetGameTimer() or not nearby(src, target) or (last[src] or 0) > GetGameTimer() then
        return false
    end
    local item = exports.olu_wallet:resolveForInspect(src, s.address)
    if not item then
        return false
    end
    local r = table.clone(item.metadata.record)
    if r.kind == "social" then
        r.number = "••• " .. tostring(r.number):sub(-4)
    end
    last[src] = GetGameTimer() + 2200
    TriggerClientEvent("olu_wallet:credential:shown", target, r)
    return true
end)
lib.callback.register("olu_wallet:credential:list", function(src)
    local identities = {}
    local options = {}
    for _, v in pairs(WalletItems:GetInventoryItems(src) or {}) do
        for k, c in pairs(WalletStudio.kinds) do
            if v.name == c.item then
                identities[v.slot] = { name = v.name, metadata = lib.table.deepclone(v.metadata) }
                options[#options + 1] = { slot = v.slot, kind = k }
                break
            end
        end
    end
    offers[src] = { rows = identities, untilMs = GetGameTimer() + 30000 }
    return options
end)
lib.callback.register("olu_wallet:credential:give", function(src, slot, target)
    local offer = offers[src]
    offers[src] = nil
    if not offer or offer.untilMs < GetGameTimer() or math.type(slot) ~= "integer" or not nearby(src, target) then
        return false
    end
    local expected = offer.rows[slot]
    local it = expected and WalletItems:GetSlot(src, slot)
    if
        not it
        or it.name ~= expected.name
        or not lib.table.matches(it.metadata, expected.metadata)
        or not WalletItems:CanCarryItem(target, it.name, 1, it.metadata)
    then
        return false
    end
    local meta = lib.table.deepclone(it.metadata)
    for k, c in pairs(WalletStudio.kinds) do
        if c.item == it.name then
            meta.oluDocument = WalletRecord(src, k, meta)
            break
        end
    end
    if not meta.oluDocument or not WalletItems:RemoveItem(src, it.name, 1, it.metadata, slot, false, true) then
        return false
    end
    local ok, added = pcall(function()
        return WalletItems:AddItem(target, it.name, 1, meta)
    end)
    if ok and added then
        return true
    end
    assert(WalletItems:AddItem(src, it.name, 1, expected.metadata, slot), "Document handoff rollback failed")
    return false
end)
AddEventHandler("playerDropped", function()
    holding[source] = nil
    offers[source] = nil
    last[source] = nil
end)
