-- Resolve providers once per resource start. Never switch inventories mid-transaction.
WalletProviders = {}
for key, res in pairs({ inventory = "ox_inventory", utility = "ox_lib", target = "ox_target" }) do
    local choice = GetConvar("olu_wallet:" .. key, "auto")
    assert(
        choice == "auto" or choice == "ox" or choice == "builtin" or key == "target" and choice == "qb",
        "Unknown wallet provider: " .. key
    )
    local available = GetResourceState(res) == "started"
    local pin = "olu_wallet:resolved_" .. key
    if choice == "auto" then
        choice = available and "ox"
            or key == "target" and GetResourceState("qb-target") == "started" and "qb"
            or "builtin"
    end
    if IsDuplicityVersion() then
        SetConvarReplicated(pin, choice)
    else
        choice = GetConvar(pin, choice)
    end
    assert(choice ~= "ox" or available, res .. " must be started before olu_wallet")
    if key == "target" then
        assert(
            choice ~= "qb" or GetResourceState("qb-target") == "started",
            "qb-target must be started before olu_wallet"
        )
        WalletProviders.targetName = choice
    end
    WalletProviders[key] = choice == "ox"
end
if WalletProviders.utility then
    assert(load(assert(LoadResourceFile("ox_lib", "init.lua")), "@@ox_lib/init.lua", "t", _ENV))()
    return
end
-- Package-private compatibility surface, not an ox_lib export or replacement resource.
local server = IsDuplicityVersion()
local handlers, pending, seq = {}, {}, 0
local function clone(x)
    if type(x) ~= "table" then
        return x
    end
    local v = {}
    for k, p in pairs(x) do
        v[k] = clone(p)
    end
    return v
end
local function same(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then
        return a == b
    end
    for k, v in pairs(a) do
        if not same(v, b[k]) then
            return false
        end
    end
    for k in pairs(b) do
        if a[k] == nil then
            return false
        end
    end
    return true
end
table.clone = table.clone or function(x)
    local y = {}
    for k, v in pairs(x) do
        y[k] = v
    end
    return y
end
lib = {
    table = { deepclone = clone, matches = same },
    string = {
        random = function(pattern)
            return (
                pattern:gsub("%.", function()
                    return string.char(math.random(65, 90))
                end)
            )
        end,
    },
}
local function transmit(event, peer, ...)
    if server then
        TriggerClientEvent(event, peer, ...)
    else
        TriggerServerEvent(event, ...)
    end
end
local call = "olu_wallet:bridge:request"
local reply = "olu_wallet:bridge:response"
local function ask(name, peer, done, ...)
    seq = seq + 1
    local id = seq
    pending[id] = { peer = peer, done = done }
    SetTimeout(18000, function()
        local req = pending[id]
        if req then
            pending[id] = nil
            req.done(nil)
        end
    end)
    transmit(call, peer, id, name, ...)
end
local function await(name, peer, ...)
    local p = promise.new()
    ask(name, peer, function(...)
        p:resolve(table.pack(...))
    end, ...)
    local a = Citizen.Await(p)
    return table.unpack(a, 1, a.n)
end
lib.callback = setmetatable({
    await = await,
    register = function(n, f)
        handlers[n] = f
    end,
}, {
    __call = function(_, ...)
        ask(...)
    end,
})
RegisterNetEvent(reply, function(id, ...)
    if type(id) ~= "number" then
        return
    end
    local req = pending[id]
    if not req or server and source ~= req.peer or not server and source ~= 65535 then
        return
    end
    pending[id] = nil
    req.done(...)
end)
local active = {}
RegisterNetEvent(call, function(id, name, ...)
    local src = source
    if not server and src ~= 65535 then
        return
    end
    if type(id) ~= "number" or math.tointeger(id) == nil or type(name) ~= "string" or not handlers[name] then
        return
    end
    if (active[src] or 0) >= 8 then
        return
    end
    active[src] = (active[src] or 0) + 1
    local out
    if server then
        out = table.pack(pcall(handlers[name], src, ...))
    else
        out = table.pack(pcall(handlers[name], ...))
    end
    active[src] = math.max(0, (active[src] or 1) - 1)
    if not out[1] then
        print(("[olu_wallet] callback failed: %s"):format(name))
        transmit(reply, src, id, nil)
    else
        transmit(reply, src, id, table.unpack(out, 2, out.n))
    end
end)
if server then
    AddEventHandler("playerDropped", function()
        local src = source
        active[src] = nil
        for id, r in pairs(pending) do
            if r.peer == src then
                pending[id] = nil
                r.done(nil)
            end
        end
    end)
end
