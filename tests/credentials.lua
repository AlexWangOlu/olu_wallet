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
    assert(next(printed.impressions))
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
-- Fix the harness seed only. Verify variety of locations independently of variations in strength.
math.randomseed(94582)
for _,kind in ipairs({'state','driver','social'}) do
    for tier=1,3 do
        local layouts, effects, portraits = {}, {}, {}
        for n=1,128 do
            local ref='WS'..tostring(n+5000)
            local record={kind=kind,first='Mara',last='Vale',number='SA-P2048'}
            WalletCredentials.register(ref,record,tier)
            local face=WalletCredentials.surface(ref,record)
            assert(face.printRef==ref and equal(face,WalletCredentials.surface(ref,record)))
            assert(WalletCredentials.result(ref,record).status=='reject' and not face.tier and not face.status)
            local keys={}
            for area,fault in pairs(face.impressions) do
                keys[#keys+1]=area;effects[fault.effect]=true
                if area=='portrait' then assert(kind~='social');portraits[fault.effect]=true end
                local lo,hi=({8,2,.4})[tier],({16,4,1})[tier]
                assert(fault.amount>=lo and fault.amount<=hi)
            end
            assert(#keys>=({3,1,1})[tier] and #keys<=({5,2,1})[tier])
            table.sort(keys);layouts[table.concat(keys,',')]=true
        end
        local count=0;for _ in pairs(layouts) do count=count+1 end
        assert(count>=8,kind..': insufficient variation in affected areas')
        for _,effect in ipairs({'double','shift','skew','fade'}) do assert(effects[effect]) end
        if kind~='social' and tier==1 then
            for _,effect in ipairs({'split','tilt','crop','band'}) do assert(portraits[effect]) end
        end
    end
end
-- Migrate both previous mark formats and premium stock once. Preserve issuer provenance.
for _,sample in ipairs({
    {marks={['278:106']={size=.78}}, tier=1},
    {marks={['278:106']={size=1.09}}, tier=2},
    {marks={print={warp=-24}},tier=1}, {marks={print={warp=2}},tier=2}, {tier=3},
}) do
    local ref='WS876';local key='credential:stock:v1:'..ref;local record={kind='driver'}
    store[key]=json.encode({issued=false,signature='unchanged',marks=sample.marks})
    local face=WalletCredentials.surface(ref,record);local saved=store[key]
    local entry=json.decode(saved)
    assert(entry.printVersion==2 and entry.signature=='unchanged' and not entry.issued)
    assert(equal(entry.marks,face.impressions))
    for _,fault in pairs(entry.marks) do assert(fault.amount<=({16,4,1})[sample.tier]) end
    dofile('server/credentials.lua')
    assert(equal(face,WalletCredentials.surface(ref,record)) and store[key]==saved)
end
assert(WalletCredentials.surface(real.oluDocumentId,real.oluDocument).impressions==nil)
print('PASS: 1152 prints, varied locations and effects, tier limits, one-time migration and stable reload')

-- Use the real registry, admin callback and KVP reload for vendor price changes.
local present=StudioRegistry.present
WalletMap={defaults=function()return {} end}
WalletStudio.historyLimit=10
function GetPlayers()return {} end
dofile('server/registry.lua')
StudioRegistry.present=present
dofile('server/issue.lua')
dofile('server/admin.lua')
local prices={100,490,900}
local function save(src,revision,values)
    return call('studio:admin',src,{op='pressPrices',revision=revision,prices=values})
end
assert(equal(call('press:prices',1,'S1'),{250,850,2400}))
assert(not call('press:prices',1,'S2'))
assert(not save(1,0,prices).ok and not save(2,1,prices).ok)
for _,bad in ipairs({{0,2,3},{1,2,2},{3,2,1},{1,2.5,3},{1,2},{1,2,'3'}}) do
    assert(not save(2,0,bad).ok)
end
assert(equal(save(2,0,prices).pressPrices,prices))
assert(not save(2,0,{3,4,5}).ok)
dofile('server/registry.lua')
assert(equal(StudioRegistry.snapshot().pressPrices,prices))
StudioRegistry.present=present
dofile('server/issue.lua')
assert(equal(call('press:prices',1,'S1'),prices))
local before=cash
now=now+2000
local bought,reason=call('press:buy',1,'S1',1,'driver','River','Stone',250)
assert(not bought and reason=='press_price_changed' and cash==before)
assert(call('press:buy',1,'S1',1,'driver','River','Stone',prices[1]) and cash==before-prices[1])
print('PASS: legacy print defects, admin pricing, persisted quotes and stale-price rejection')
