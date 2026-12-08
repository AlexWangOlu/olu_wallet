local config = WalletCredentialDesk
local function permitted(src,entry)
    entry=entry or "command"
    if not (entry=="command" and config.command or entry=="item" and config.useItem or entry=="practice" and config.practiceCommand and IsPlayerAceAllowed(src,WalletStudio.permission)) then return false end
    local ped = GetPlayerPed(src)
    if not config.enabled or (not config.useItem and not config.command and not config.practiceCommand) or ped == 0 or GetEntityHealth(ped) <= 0 or ((config.requireItem or entry=="item") and WalletItems:Search(src, "count", config.reader) < 1) then
        return false
    end
    if not config.restrictJobs or (config.permission and IsPlayerAceAllowed(src, config.permission)) then
        return true
    end
    local p = WalletIdentity(src)
    local job = p and p.job
    if WalletFramework.name == "esx" then
        local player = exports.es_extended:getSharedObject().GetPlayerFromId(src)
        job = player and player.getJob()
    end
    return job and config.jobs[job.name] and (not config.requireDuty or job.onduty ~= false)
end
local kinds = { driver_license = "driver", id_card = "state", social_security_card = "social" }
local function read(src, slot)
    local it = math.type(slot) == "integer" and WalletItems:GetSlot(src, slot)
    local kind = it and kinds[it.name]
    if not kind then
        return
    end
    return it.metadata.oluDocumentId, WalletRecord(src, kind, it.metadata)
end
local windows = {}
lib.callback.register("olu_wallet:reader:open", function(src,entry)
    if not permitted(src,entry) then
        return
    end
    local s = { entry=entry, expires = GetGameTimer() + 90000, slots = {} }
    local cards = {}
    for i, v in pairs(WalletItems:GetInventoryItems(src) or {}) do
        if kinds[v.name] then
            local slot = tonumber(v.slot or i)
            s.slots[slot] = { name = v.name, meta = lib.table.deepclone(v.metadata) }
            cards[#cards + 1] = { slot = slot, kind = kinds[v.name] }
        end
    end
    windows[src] = s
    table.sort(cards, function(a, b)
        return a.slot < b.slot
    end)
    local presented = GetResourceState("bl_idcard") == "started"
        and pcall(function()
            exports.bl_idcard:walletPresentedCard(0, "")
        end)
    return { cards = cards, presented = presented, practice = config.practiceCommand and IsPlayerAceAllowed(src, WalletStudio.permission) }
end)
lib.callback.register("olu_wallet:reader:scan", function(src, mode, key, token)
    local s = windows[src]
    windows[src] = nil
    if not s or s.image or s.expires < GetGameTimer() or not permitted(src,s.entry) then
        return
    end
    local serial, r
    if mode == "inventory" then
        local expected = s.slots[key]
        local it = expected and WalletItems:GetSlot(src, key)
        if not it or it.name ~= expected.name or not lib.table.matches(it.metadata, expected.meta) then
            return
        end
        serial, r = read(src, key)
    elseif
        mode == "aim"
        and math.type(key) == "integer"
        and key ~= src
        and GetPlayerName(key)
        and type(token) == "string"
        and #token == 16
        and GetResourceState("bl_idcard") == "started"
    then
        local a, b = GetPlayerPed(src), GetPlayerPed(key)
        if
            b == 0
            or GetPlayerRoutingBucket(src) ~= GetPlayerRoutingBucket(key)
            or Player(src).state.instance ~= Player(key).state.instance
            or #(GetEntityCoords(a) - GetEntityCoords(b)) > config.range
        then
            return
        end
        local ok, owner, address = pcall(function()
            return exports.bl_idcard:walletPresentedCard(key, token)
        end)
        if not ok or not owner or not address then
            return
        end
        local current = exports.olu_wallet:resolveForInspect(owner, address)
        if not current then
            return
        end
        if address.loose then
            serial, r = read(owner, address.slot)
        else
            local w = WalletItems:GetSlot(owner, address.slot)
            local e = w and (w.metadata.oluDocuments or {})[address.kind]
            if e and e.id == address.entry then
                serial, r = e.metadata.oluDocumentId, e.record
            end
        end
    end
    if not r then return end
    local result=WalletCredentials.result(serial,r)
    local image=r.kind~='social' and StudioRegistry.portrait(r)
    if type(image)=='string' and #image<=70000 and image:match('^data:image/jpeg;base64,') then
        s.image=image;s.offset=1;s.expires=GetGameTimer()+12000;s.slots={};windows[src]=s;result.photoBytes=#image
    end
    return result
end)
lib.callback.register('olu_wallet:reader:photo',function(src,offset)
    local s=windows[src];if not s or not s.image or s.expires<GetGameTimer() or offset~=s.offset or not permitted(src,s.entry) then return end
    local chunk=s.image:sub(offset,offset+4095);s.offset=offset+#chunk;if s.offset>#s.image then windows[src]=nil end;return chunk
end)
AddEventHandler("playerDropped", function()
    windows[source] = nil
end)
