dofile('config/credentials.lua')
-- No FXServer, database or ox library. Exercise the real callback and pocket adapters.
local handlers, events, kv, timers, settings = {}, {}, {}, {}, {}
local function copy(t)
    return lib.table.deepclone(t)
end
local outbound
function RegisterNetEvent(name, cb)
    handlers[name] = cb
end
function AddEventHandler(name, cb)
    events[name] = cb
end
function TriggerClientEvent(...)
    outbound = table.pack(...)
end
function SetTimeout(_, cb)
    timers[#timers + 1] = cb
end
function IsDuplicityVersion()
    return true
end
function SetConvarReplicated(k, v)
    settings[k] = v
end
function GetConvar(k, d)
    return settings[k] or d
end
local states = {}
function GetResourceState(id)
    return states[id] or "missing"
end
states.ox_target = "started"
dofile("shared/providers.lua")
assert(WalletProviders.target and not WalletProviders.utility and not WalletProviders.inventory)
states.ox_target = nil
states["qb-target"] = "started"
dofile("shared/providers.lua")
assert(WalletProviders.targetName == "qb")
states["qb-target"] = nil
dofile("shared/providers.lua")
assert(not WalletProviders.target and settings["olu_wallet:resolved_target"] == "builtin")
settings["olu_wallet:inventory"] = "ox"
assert(not pcall(dofile, "shared/providers.lua"))
settings["olu_wallet:inventory"] = nil
dofile("shared/providers.lua")
local result
lib.callback("proof", 15, function(...)
    result = table.pack(...)
end)
local id = outbound[3]
source = 16
handlers["olu_wallet:bridge:response"](id, "bad")
assert(not result)
source = 15
handlers["olu_wallet:bridge:response"](id, true, nil, "proof")
assert(result.n == 3 and result[1] and result[3] == "proof")
handlers["olu_wallet:bridge:response"](id, "extra")
assert(result.n == 3)
local function rpc(src, name, ...)
    source = src
    outbound = nil
    handlers["olu_wallet:bridge:request"](31, name, ...)
    assert(outbound and outbound[1] == "olu_wallet:bridge:response" and outbound[2] == src and outbound[3] == 31)
    return table.unpack(outbound, 4, outbound.n)
end
WalletFramework = { name = "standalone" }
WalletAtelier = { items = { olu_saddle_wallet = "saddle" } }
GlobalState = {}
function GetPlayerIdentifierByType(src)
    return "license:test" .. src
end
function GetPlayerName(src)
    return "Player " .. src
end
function GetResourceKvpString(k)
    return kv[k]
end
function SetResourceKvp(k, v)
    kv[k] = v
end
local values = {}
json = {
    encode = function(t)
        values[#values + 1] = copy(t)
        return tostring(#values)
    end,
    decode = function(k)
        return copy(values[tonumber(k)])
    end,
}
function RegisterCommand(n, _, restricted)
    assert(n == "walletgrant" and restricted)
end
local grant
exports = function(n, fn)
    if n == "AddPocketItem" then
        grant = fn
    end
end
local used
function TriggerEvent(...)
    used = table.pack(...)
end
local bucket = 0
function GetPlayerRoutingBucket()
    return bucket
end
function GetPlayerPed()
    return 1
end
function GetEntityHealth()
    return 200
end
function Player()
    return { state = {} }
end
function GetPlayers()
    return { 1, 2 }
end
local near = setmetatable({}, {
    __sub = function()
        return setmetatable({}, {
            __len = function()
                return 1
            end,
        })
    end,
})
function GetEntityCoords()
    return near
end
dofile("server/pocket.lua")
local I = WalletItems
assert(grant(1, "olu_saddle_wallet", 1, { serial = "A" }))
assert(not grant(1, "unrelated", 1))
assert(not grant(1, "driver_license", 2))
assert(not I:AddItem(1, "money", 1, nil, 49))
assert(grant(1, "money", 40))
assert(I:AddItem(1, "money", 10, nil, 4))
assert(I:Search(1, "count", "money") == 50 and I:Search(2, "count", "money") == 0)
assert(not I:RemoveItem(1, "money", 51))
assert(I:Search(1, "count", "money") == 50)
assert(I:RemoveItem(1, "money", 10, nil, 4))
assert(I:AddItem(1, "money", 10, nil, 4))
assert(I:GetSlot(1, 4).count == 10)
local row = I:GetSlot(1, 1)
row.metadata.serial = "tamper"
assert(I:GetSlot(1, 1).metadata.serial == "A")
assert(grant(1, "driver_license", 1, { serial = "D" }))
assert(rpc(1, "olu_wallet:pocket:read", 3) and used[4] == 3 and used[5].serial == "D")
assert(not rpc(2, "olu_wallet:pocket:read", 3))
assert(#rpc(1, "olu_wallet:pocket:list") == 4)
local d = I:CustomDrop("", { { "money", 5 } }, near)
bucket = 8
assert(not rpc(2, "olu_wallet:pocket:pickup", d))
bucket = 0
assert(rpc(2, "olu_wallet:pocket:pickup", d))
assert(not rpc(2, "olu_wallet:pocket:pickup", d) and I:Search(2, "count", "money") == 5)
for _ = 5, 48 do
    assert(grant(1, "id_card", 1))
end
assert(not I:CanCarryItem(1, "id_card", 1))
assert(grant(1, "money", 1))
print(
    "PASS: independent providers, peer-bound RPC, pocket isolation, exact-slot refunds, verified documents, single-use pickup, full pocket"
)

-- Exercise both alternate clerk handoffs, including route teardown.
local targetOptions, removed, selected
exports = {
    ["qb-target"] = {
        AddTargetEntity = function(_, e, o)
            assert(e == 9)
            targetOptions = o
        end,
        RemoveTargetEntity = function(_, e, label)
            assert(e == 9)
            removed = label
        end,
    },
}
function DoesEntityExist()
    return true
end
WalletProviders = { targetName = "qb", utility = true }
states["qb-target"] = "started"
dofile("client/providers.lua")
local clerk = {
    label = "Speak",
    distance = 2.4,
    onSelect = function()
        selected = true
    end,
}
WalletTarget:addLocalEntity(9, { clerk })
assert(targetOptions.distance == 2.4)
targetOptions.options[1].action()
assert(selected)
WalletTarget:removeLocalEntity(9)
assert(removed == "Speak")
local loop
function CreateThread(fn)
    loop = coroutine.create(fn)
end
function IsNuiFocused()
    return false
end
function IsGameplayCamRendering()
    return true
end
function PlayerPedId()
    return 1
end
function BeginTextCommandDisplayHelp() end
function AddTextComponentSubstringPlayerName() end
function EndTextCommandDisplayHelp() end
function IsControlJustReleased(_, key)
    return key == 38
end
function Wait(ms)
    coroutine.yield(ms)
end
WalletHints={show=function()end,pressed=function(owner,id)return owner=='site' and id=='use' end}
WalletProviders.targetName = "builtin"
dofile("client/providers.lua")
selected = false
WalletTarget:addLocalEntity(9, { clerk })
local ok, ms = coroutine.resume(loop)
assert(ok and ms == 0 and selected)
WalletTarget:removeLocalEntity(9)
selected = false
ok, ms = coroutine.resume(loop)
assert(ok and ms > 0 and not selected)
print("PASS: qb-target registration/cleanup and E proximity handoff/idle")
