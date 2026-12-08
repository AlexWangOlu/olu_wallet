-- A separate, server-owned wallet pocket, not an emulator of another inventory.
-- Reads are copies. Only this adapter persists changes; no KVP keys come from NUI.
if WalletProviders.inventory then
    WalletItems = exports.ox_inventory
    return
end
local I = {}
WalletItems = I
local docs = { id_card = true, driver_license = true, social_security_card = true }
local function allowed(n)
    return n == "money" or n == WalletCredentialDesk.reader or docs[n] or WalletAtelier.items[n]
end
local function owner(src)
    if WalletFramework.name == "standalone" then
        return GetPlayerIdentifierByType(src, "license")
    end
    local p = WalletIdentity(src)
    return p and p.citizenid and (WalletFramework.name .. ":" .. p.citizenid)
end
local function read(src)
    local id = owner(src)
    if not id then
        return
    end
    local key = "pocket:v1:" .. id
    local raw = GetResourceKvpString(key)
    local rows = {}
    if raw then
        local items = json.decode(raw)
        assert(type(items) == "table", "Invalid pocket store")
        for _, v in pairs(items) do
            rows[v.slot] = v
        end
    end
    return rows, key, id
end
local function save(src, rows, key)
    local out = {}
    for _, v in pairs(rows) do
        out[#out + 1] = v
    end
    SetResourceKvp(key, json.encode(out))
    TriggerClientEvent("olu_wallet:pocket:changed", src)
end
function I:GetInventory(src)
    local id = owner(src)
    return id and { owner = id, player = { name = GetPlayerName(src) } }
end
function I:GetInventoryItems(src)
    local rows = read(src)
    return rows
end
function I:GetSlot(src, slot)
    local rows = read(src)
    return rows and rows[slot]
end
function I:Search(src, _, name)
    local n = 0
    for _, v in pairs(self:GetInventoryItems(src) or {}) do
        if v.name == name then
            n = n + v.count
        end
    end
    return n
end
function I:SetMetadata(src, slot, meta)
    local rows, key = read(src)
    if rows and rows[slot] then
        rows[slot].metadata = meta
        save(src, rows, key)
        return true
    end
end
local function dest(rows, name, n, preferred)
    if
        type(name) ~= "string"
        or not allowed(name)
        or type(n) ~= "number"
        or not math.tointeger(n)
        or n < 1
        or n > 2147483646
        or name ~= "money" and n ~= 1
    then
        return
    end
    local function fits(i)
        local v = rows[i]
        return not v or name == "money" and v.name == name and v.count + n < 2147483647
    end
    if preferred then
        if math.type(preferred) == "integer" and preferred >= 1 and preferred <= 48 and fits(preferred) then
            return preferred
        end
        return
    end
    if name == "money" then
        for i, v in pairs(rows) do
            if v.name == name and fits(i) then
                return i
            end
        end
    end
    for i = 1, 48 do
        if fits(i) then
            return i
        end
    end
end
function I:CanCarryItem(src, name, n)
    local rows = read(src)
    return rows and dest(rows, name, n) ~= nil
end
function I:AddItem(src, name, n, meta, slot)
    local rows, key = read(src)
    if not rows or (meta ~= nil and type(meta) ~= "table") then
        return false
    end
    slot = dest(rows, name, n, slot)
    if not slot then
        return false
    end
    local it = rows[slot] or { name = name, slot = slot, count = 0, metadata = meta or {}, label = name }
    it.count = it.count + n
    rows[slot] = it
    save(src, rows, key)
    return true
end
function I:RemoveItem(src, name, n, meta, slot)
    if type(n) ~= "number" or not math.tointeger(n) or n < 1 then
        return false
    end
    local rows, key = read(src)
    if not rows then
        return false
    end
    for i, v in pairs(rows) do
        if (not slot or slot == i) and v.name == name and (not meta or lib.table.matches(v.metadata, meta)) then
            local take = math.min(n, v.count)
            v.count = v.count - take
            n = n - take
            if v.count == 0 then
                rows[i] = nil
            end
            if n == 0 then
                save(src, rows, key)
                return true
            end
        end
    end
    return false
end
lib.callback.register("olu_wallet:pocket:list", function(src)
    local rows = {}
    for _, v in pairs(I:GetInventoryItems(src) or {}) do
        rows[#rows + 1] = { slot = v.slot, name = v.name, count = v.count, label = v.metadata.label or v.label }
    end
    return rows
end)
lib.callback.register("olu_wallet:pocket:read", function(src, slot)
    local it = type(slot) == "number" and I:GetSlot(src, slot)
    if not it or not docs[it.name] then
        return false
    end
    TriggerEvent("olu_wallet:pocket:used", src, it.name, slot, it.metadata)
    return true
end)
-- Grants are server/ACE only. No starter money, client grants or migration from ox.
RegisterCommand("walletgrant", function(_, args)
    local src = tonumber(args[1])
    local n = tonumber(args[3] or 1)
    if src and GetPlayerName(src) and n and allowed(args[2]) then
        I:AddItem(src, args[2], n)
    end
end, true)
exports("AddPocketItem", function(src, name, count, meta)
    return I:AddItem(src, name, count, meta)
end)
local drops, seq = {}, 0
GlobalState.oluWalletHasCashDrops = false
local function broadcast(id, d)
    for _, idString in ipairs(GetPlayers()) do
        local p = tonumber(idString)
        local ped = GetPlayerPed(p)
        if
            ped ~= 0
            and GetPlayerRoutingBucket(p) == 0
            and Player(p).state.instance == d.instance
            and #(GetEntityCoords(ped) - d.pos) < 50
        then
            TriggerClientEvent("olu_wallet:pocket:ground", p, id, d.pos, d.instance)
        end
    end
end
local function remove(id)
    drops[id] = nil
    TriggerClientEvent("olu_wallet:pocket:ground", -1, id, false)
    if not next(drops) then
        GlobalState.oluWalletHasCashDrops = false
    end
end
function I:CustomDrop(_, items, pos, _, _, instance)
    seq = seq + 1
    local id = seq
    local d = { id = id, pos = pos, count = items[1][2], instance = instance }
    drops[id] = d
    GlobalState.oluWalletHasCashDrops = true
    broadcast(id, d)
    SetTimeout(900000, function()
        if drops[id] == d then
            remove(id)
        end
    end)
    return id
end
lib.callback.register("olu_wallet:pocket:groundList", function(src)
    local out = {}
    local ped = GetPlayerPed(src)
    if ped == 0 or GetPlayerRoutingBucket(src) ~= 0 then
        return out
    end
    local pos, instance = GetEntityCoords(ped), Player(src).state.instance
    for id, d in pairs(drops) do
        if instance == d.instance and #(pos - d.pos) < 50 then
            out[#out + 1] = { id = id, pos = d.pos, instance = d.instance }
        end
    end
    return out
end)
lib.callback.register("olu_wallet:pocket:pickup", function(src, id)
    local d = type(id) == "number" and drops[id]
    local ped = GetPlayerPed(src)
    if
        not d
        or ped == 0
        or GetEntityHealth(ped) <= 0
        or GetPlayerRoutingBucket(src) ~= 0
        or Player(src).state.instance ~= d.instance
        or #(GetEntityCoords(ped) - d.pos) > 2.1
    then
        return false
    end
    if not I:AddItem(src, "money", d.count) then
        return false
    end
    remove(id)
    return true
end)
