-- Immutable published sheets; the registry (not client art or item metadata) owns access.
local S = PermitSchema
local prefix = "permits:v1:"
local function get(k)
	local raw = GetResourceKvpString(prefix .. k)
	return raw and json.decode(raw)
end
local function put(k, v)
	SetResourceKvp(prefix .. k, json.encode(v))
end
local index = get("types") or {}
local function sheet(key, rev)
	return get(("sheet:%s:%d"):format(key, rev))
end
local function entries(cid)
	return get("holder:" .. cid) or {}
end
local function fail(code)
	return { ok = false, error = code }
end
local function nextId(key)
	local n = GetResourceKvpInt(prefix .. key) + 1
	SetResourceKvpInt(prefix .. key, n)
	return n
end
local function state(r)
	return r.revoked and "revoked" or (r.untilTime <= os.time() and "expired" or "active")
end
local function public(r)
	return {
		key = r.key,
		title = r.title,
		revision = r.revision,
		serial = r.serial,
		name = r.name,
		birth = r.birth,
		issuedAt = r.at,
		expiresAt = r.untilTime,
		status = state(r),
	}
end
local function byHolder(cid, key)
	if type(cid) ~= "string" or #cid > 128 or not S.key(key) then
		return
	end
	local r = entries(cid)[key]
	if r then
		return public(r)
	end
end
exports("GetPermit", byHolder)
exports("HasPermit", function(cid, key)
	local r = byHolder(cid, key)
	return r ~= nil and r.status == "active"
end)
exports("PlayerHasPermit", function(src, key)
	local p = WalletIdentity(src)
	local r = p and byHolder(p.citizenid, key)
	return r ~= nil and r.status == "active"
end)
local function list(t)
	local a = {}
	for _, v in pairs(t) do
		a[#a + 1] = v
	end
	table.sort(a, function(x, y)
		return x.key < y.key
	end)
	return a
end
local function myRecords(p)
	local t = {}
	for k, r in pairs(entries(p.citizenid)) do
		t[k] = public(r)
	end
	return list(t)
end
local uploads = {}
local chunkSize = 4096
local function asset(id)
	return GetResourceKvpString(prefix .. "asset:" .. id)
end
local function grant(src, p, key, revoke, expected)
	local meta = index[key]
	if not meta or meta.live == 0 then
		return fail("publish_first")
	end
	local rows = entries(p.citizenid)
	local old = rows[key]
	local now = os.time()
	local r
	if revoke then
		if not old or old.serial ~= expected or state(old) ~= "active" then
			return fail("changed")
		end
		r = old
		r.revoked = now
	else
		if old and state(old) == "active" then
			return fail("already_active")
		end
		local d = sheet(key, meta.live)
		if not d then
			return fail("missing")
		end
		r = {
			key = key,
			title = d.title,
			revision = meta.live,
			name = StudioRegistry.name(p),
			birth = (p.charinfo or {}).birthdate or "",
			at = now,
			untilTime = now + d.days * 86400,
			serial = ("LS-%08d"):format(nextId("serial")),
		}
		local image = GetResourceKvpString("studio:latest:" .. p.citizenid)
		if image and #image <= 70000 and image:sub(1, 23) == "data:image/jpeg;base64," then
			SetResourceKvp(prefix .. "photo:" .. p.citizenid .. ":" .. key, image)
			r.photo = true
		end
		rows[key] = r
	end
	put("holder:" .. p.citizenid, rows)
	local view = public(r)
	TriggerEvent("olu_wallet:permitChanged", p.citizenid, key, view.status, view.serial)
	StudioRegistry.log(
		StudioRegistry.name(WalletIdentity(src)),
		WalletL(revoke and "permit_log_revoke" or "permit_log_issue"),
		r.title .. " · " .. r.serial
	)
	return { ok = true, record = view }
end
local function handle(src, a)
	if type(a) ~= "table" then
		return fail("invalid")
	end
	local op = a.op
	if op == "mine" or op == "view" or op == "blob" then
		local p = WalletIdentity(src)
		if not p then
			return fail("missing")
		end
		if op == "mine" then
			return { ok = true, records = myRecords(p) }
		end
		if not S.key(a.key) then
			return fail("invalid")
		end
		local r = entries(p.citizenid)[a.key]
		if not r or r.serial ~= a.serial then
			return fail("changed")
		end
		local d = sheet(r.key, r.revision)
		if not d then
			return fail("missing")
		end
		if op == "view" then
			return { ok = true, layout = d, record = public(r), photo = r.photo == true }
		end
		local image
		if a.id == "photo" and r.photo then
			image = GetResourceKvpString(prefix .. "photo:" .. p.citizenid .. ":" .. r.key)
		else
			for _, v in ipairs(d.layers) do
				if v.type == "image" and v.value == a.id then
					image = asset(a.id)
					break
				end
			end
		end
		if not image or not S.int(a.offset, 1, #image) then
			return fail("invalid")
		end
		return { ok = true, part = image:sub(a.offset, a.offset + chunkSize - 1), length = #image }
	end
	if not IsPlayerAceAllowed(src, WalletStudio.permission) or not WalletIdentity(src) then
		return fail("denied")
	end
	if op == "list" then
		return { ok = true, templates = list(index) }
	end
	if op == "upload" then
		local u = uploads[src]
		if not S.int(a.offset, 1, 65536) or type(a.part) ~= "string" or #a.part > chunkSize or #a.part == 0 then
			return fail("image")
		end
		if a.offset == 1 then
			u = { data = "", at = GetGameTimer() }
			uploads[src] = u
		end
		if not u or GetGameTimer() - u.at > 60000 or #u.data + 1 ~= a.offset or #u.data + #a.part > 65536 then
			uploads[src] = nil
			return fail("image")
		end
		u.data = u.data .. a.part
		if a.done ~= true then
			return { ok = true }
		end
		uploads[src] = nil
		if
			not (
				u.data:match("^data:image/jpeg;base64,/9j/[A-Za-z0-9+/]+=*$/")
				or u.data:match("^data:image/png;base64,iVBORw0KGgo[A-Za-z0-9+/]+=*$")
			) or GetResourceKvpInt(prefix .. "assets") >= 512
		then
			return fail("image")
		end
		local id = nextId("assets")
		SetResourceKvp(prefix .. "asset:" .. id, u.data)
		return { ok = true, id = id }
	elseif op == "art" then
		if not S.int(a.id, 1, 512) then
			return fail("image")
		end
		local image = asset(a.id)
		if not image or not S.int(a.offset, 1, #image) then
			return fail("image")
		end
		return { ok = true, part = image:sub(a.offset, a.offset + chunkSize - 1), length = #image }
	end
	if not S.key(a.key) then
		return fail("key")
	end
	local m = index[a.key]
	if op == "load" and m then
		return { ok = true, meta = m, layout = get("draft:" .. a.key) }
	end
	if op == "save" or op == "publish" then
		if a.base ~= (m and m.version or 0) then
			return fail("changed")
		end
		if not m and #list(index) >= 64 then
			return fail("limit")
		end
		local d = S.clean(a.layout, function(id)
			return asset(id) ~= nil
		end)
		if not d or d.key ~= a.key then
			return fail("invalid")
		end
		if op == "publish" and #d.layers == 0 then
			return fail("empty")
		end
		m = m or { key = a.key, live = 0, version = 0 }
		m.version = m.version + 1
		m.title = d.title
		put("draft:" .. a.key, d)
		if op == "publish" then
			put("sheet:" .. a.key .. ":" .. m.version, d)
			m.live = m.version
		end
		index[a.key] = m
		put("types", index)
		return { ok = true, meta = m }
	end
	if op == "issue" or op == "revoke" or op == "status" then
		if op == "issue" and m and a.live ~= m.live then
			return fail("changed")
		end
		if not S.int(a.target, 1, 65535) then
			return fail("holder")
		end
		local p = WalletIdentity(a.target)
		if not p or p.citizenid ~= a.cid then
			return fail("holder")
		end
		if op == "status" then
			return { ok = true, record = byHolder(p.citizenid, a.key) }
		end
		return grant(src, p, a.key, op == "revoke", a.serial)
	end
	return fail("invalid")
end
lib.callback.register("olu_wallet:permits", handle)
AddEventHandler("playerDropped", function()
	uploads[source] = nil
end)
