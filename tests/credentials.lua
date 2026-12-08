-- Exercise the server decision paths with two different holders and a third (off-duty) player.
local callbacks, events, store, bag = {}, {}, {}, { [1] = {}, [2] = {}, [3] = {} }
local function copy(o)
    if type(o) ~= "table" then
        return o
    end
    local t = {}
    for k, v in pairs(o) do
        t[k] = copy(v)
    end
    return t
end
local function equal(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then
        return a == b
    end
    for k, v in pairs(a) do
        if not equal(v, b[k]) then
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
table.clone = copy
lib = { callback = {
    register = function(n, f)
        callbacks[n] = f
    end,
}, table = {
    matches = equal,
    deepclone = copy,
} }
json = json or require("cjson")
function SetResourceKvp(k, v)
    store[k] = v
end
function GetResourceKvpString(k)
    return store[k]
end
function AddEventHandler(n, f)
    events[n] = f
end
local now = 2000
function GetGameTimer()
    return now
end
function GetPlayerPed(s)
    return s
end
function GetEntityHealth()
    return 150
end
function GetPlayerName(s)
    return "Player " .. s
end
local bucket = {}
function GetPlayerRoutingBucket(src)
    return bucket[src] or 0
end
function Player()
    return { state = {} }
end
local distance = 1
function GetEntityCoords()
    return setmetatable({}, {
        __sub = function()
            return setmetatable({}, {
                __len = function()
                    return distance
                end,
            })
        end,
    })
end
function GetResourceState()
    return "started"
end
function IsPlayerAceAllowed(src)
    return src == 2
end
WalletFramework = { name = "standalone" }
function WalletIdentity(s)
    return { citizenid = "P" .. s, charinfo = { firstname = "P", lastname = tostring(s) } }
end
WalletBoutique = { account = "bank" }
local cash = 4000
function WalletFramework.debit(_, _, n)
    if cash < n then
        return false
    end
    cash = cash - n
    return true
end
function WalletFramework.credit(_, _, n)
    cash = cash + n
    return true
end
WalletStudio = { kinds = { driver = { item = "driver_license", label = "Licence" } } }
dofile("config/credentials.lua")
WalletItems = {}
function WalletItems:GetSlot(s, i)
    return bag[s][i]
end
function WalletItems:GetInventoryItems(s)
    return bag[s]
end
function WalletItems:CanCarryItem()
    return true
end
function WalletItems:AddItem(s, n, count, meta, slot)
    slot = slot or #bag[s] + 1
    bag[s][slot] = { name = n, slot = slot, count = count, metadata = copy(meta) }
    return true
end
function WalletItems:RemoveItem(s, _, _, _, slot)
    bag[s][slot] = nil
    return true
end
function WalletItems:Search(s, _, name)
    for _, it in pairs(bag[s]) do
        if it.name == name then
            return it.count
        end
    end
    return 0
end
function WalletL(k)
    return k
end
function TriggerEvent() end
dofile("server/documents.lua")
WalletFramework.publicId = function(id)
    return id
end
StudioRegistry = {
    db = { sequence = 0, counts = { driver = 0 }, daily = {} },
    present = function(s, id, role)
        if id == "S1" and role == "press" then
            return WalletIdentity(s)
        end
    end,
    portrait = function() end,
    name = function()
        return "Desk"
    end,
    log = function() end,
}
dofile("server/credentials.lua")
dofile("server/issue.lua")
dofile("server/presentation.lua")
dofile("server/reader.lua")
local function call(n, ...)
    return callbacks["olu_wallet:" .. n](...)
end
assert(not call("press:buy", 1, "S2", 1, "driver", "Jack", "Ryan") and cash == 4000)
for tier = 1, 3 do
    now = now + 2000
    assert(call("press:buy", 1, "S1", tier, "driver", "Casey", "Vale"))
    local m = bag[1][tier].metadata
    assert(not m.tier and not m.oluDocument.impressions and m.firstname == "Casey")
    local id = m.oluDocumentId
    local printed = WalletCredentials.surface(id, m.oluDocument)
    assert((printed.impressions ~= nil) == (tier ~= 3))
    assert(equal(printed, WalletCredentials.surface(id, m.oluDocument)))
    assert(WalletCredentials.result(id, m.oluDocument).status == "reject")
end
assert(cash == 500 and StudioRegistry.db.counts.driver == 0)
assert(StudioRegistry.issue({ cid = "P1", target = 1, kind = "driver" }, "registrar").ok)
local real = bag[1][4].metadata
assert(WalletCredentials.result(real.oluDocumentId, real.oluDocument).status == "valid")
local wrong = copy(real.oluDocument)
wrong.first = "Other"
assert(WalletCredentials.result(real.oluDocumentId, wrong).status == "reject")
assert(WalletCredentials.result("legacy", wrong).status == "unknown")
WalletItems:AddItem(2, WalletCredentialDesk.reader, 1, {})
assert(not call("reader:open", 3))
assert(not call("reader:open", 1))
call("credential:list", 1)
assert(call("credential:give", 1, 3, 2))
assert(not bag[1][3] and bag[2][2].metadata.oluDocument.owner == "P1")
assert(call("reader:open", 2).cards[1].slot == 2)
assert(call("reader:scan", 2, "inventory", 2).status == "reject")
assert(not call("reader:scan", 2, "inventory", 2))
local token = ("a"):rep(16)
exports = {
    bl_idcard = {
        walletPresentedCard = function(_, who, t)
            if who == 1 and t == token then
                return 1, { loose = true, slot = 4 }
            end
        end,
    },
    olu_wallet = {
        resolveForInspect = function()
            return {}
        end,
    },
}
assert(call("reader:open", 2))
distance = 8
assert(not call("reader:scan", 2, "aim", 1, token))
distance = 1
assert(call("reader:open", 2))
bucket[1] = 4
assert(not call("reader:scan", 2, "aim", 1, token))
bucket[1] = nil
assert(call("reader:open", 2))
assert(call("reader:scan", 2, "aim", 1, token).status == "valid")
print(
    "PASS: price tiers, neutral item metadata, persistent print variation, provenance, handoff, possession, scan session, range and routing"
)
-- Entry switches are enforced on the server, not just hidden in the client.
local cfg=WalletCredentialDesk
cfg.enabled=false;assert(not call('reader:open',2,'item'));cfg.enabled=true
cfg.command=false;assert(not call('reader:open',2,'command'));assert(call('reader:open',2,'item'))
cfg.command='idscan';cfg.useItem=false;assert(not call('reader:open',2,'item'))
cfg.requireItem=false;cfg.restrictJobs=false;assert(call('reader:open',1,'command'));cfg.useItem=true;assert(not call('reader:open',1,'item'))
assert(not call('reader:open',1,'practice'));cfg.practiceCommand=false;assert(not call('reader:open',2,'practice'))
for _,kind in ipairs({'state','driver','social'}) do
  for tier=1,3 do
    local variants={};for n=1,48 do
      local ref='WS'..tostring(n+5000);local r={kind=kind,first='Mara',last='Vale',number='SA-P2048'}
      WalletCredentials.register(ref,r,tier);local face=WalletCredentials.surface(ref,r);assert(face.printRef==ref)
      assert(equal(face,WalletCredentials.surface(ref,r)));assert(WalletCredentials.result(ref,r).status=='reject');assert(not face.tier and not face.status)
      variants[json.encode(face.impressions or {})]=true
    end
    local count=0;for _ in pairs(variants)do count=count+1 end;assert(tier==3 and count==1 or tier<3 and count>5)
  end
end
print('PASS: command / item / ACE settings, three document stocks and stable randomized impressions')
