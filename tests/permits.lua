-- Run from the resource root with Lua 5.4 and lua-cjson.
json = json or require("cjson")
local kv, n, api, callbacks = {}, {}, {}, {}
local players = {
	[1] = { citizenid = "A", charinfo = { firstname = "Clerk" } },
	[2] = { citizenid = "B", charinfo = { firstname = "Mara", birthdate = "1998-04-12" } },
}
local t = 1800000000
os.time = function()
	return t
end
function GetGameTimer()
	return t
end
function SetResourceKvp(k, v)
	kv[k] = v
end
function GetResourceKvpString(k)
	return kv[k]
end
function GetResourceKvpInt(k)
	return n[k] or 0
end
function SetResourceKvpInt(k, v)
	n[k] = v
end
function exports(k, v)
	api[k] = v
end
function AddEventHandler() end
function TriggerEvent() end
WalletStudio = { permission = "olu_wallet.admin", kinds = { driver = {}, state = {}, social = {} } }
StudioRegistry = {
	name = function(p)
		return p.charinfo.firstname
	end,
	log = function() end,
}
WalletIdentity = function(s)
	return players[s]
end
function WalletL(v)
	return v
end
function IsPlayerAceAllowed(s)
	return s == 1
end
lib = { callback = {
	register = function(k, v)
		callbacks[k] = v
	end,
} }
dofile("server/permit_schema.lua")
dofile("server/permits.lua")
local call = callbacks["olu_wallet:permits"]
local d = {
	key = "bus_operator",
	title = "Transit",
	stock = "paper",
	days = 3,
	layers = { { type = "field", value = "name", font = "sans", size = 24, color = "#202020", x = 0, y = 20, w = 400, h = 50, opacity = 80 } },
}
local function edit(s, op, base)
	return call(s, { op = op, key = d.key, layout = d, base = base })
end
assert(not edit(2, "publish", 0).ok)
d.layers[1].value = "job"
assert(not edit(1, "publish", 0).ok)
d.layers[1].value = "name"
assert(edit(1, "save", 0).ok)
local a = { op = "issue", key = d.key, cid = "B", target = 2, live = 2 }
assert(not call(1, a).ok)
assert(edit(1, "publish", 1).ok and not edit(1, "save", 1).ok)
assert(not call(2, a).ok)
local r = call(1, a)
assert(r.ok and not call(1, a).ok and api.PlayerHasPermit(2, d.key))
local serial = r.record.serial
assert(not api.PlayerHasPermit(1, d.key) and api.HasPermit("B", d.key))
d.title = "Transit II"
assert(edit(1, "publish", 2).ok)
local addr = { op = "view", key = d.key, serial = serial }
assert(not call(1, addr).ok and call(2, addr).layout.title == "Transit")
assert(call(2, { op = "mine" }).records[1].name == "Mara")
a.op = "revoke"
a.serial = "wrong"
assert(not call(1, a).ok)
a.serial = serial
assert(call(1, a).ok and not api.HasPermit("B", d.key))
a.op = "issue"
a.live = 3
assert(call(1, a).record.serial ~= serial)
t = t + 3 * 86400
assert(api.GetPermit("B", d.key).status == "expired" and not api.PlayerHasPermit(2, d.key))
print("PASS: permit schema, admin boundary, revision pinning, holder isolation, issue, revoke and expiry")
