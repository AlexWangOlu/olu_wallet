-- Server-owned permit schema. No HTML, remote URLs, Lua expressions or framework permission names.
PermitSchema = {}
local S = PermitSchema
S.fields = { name = true, birth = true, serial = true, issued = true, expires = true, title = true }
local types = { text = true, field = true, photo = true, image = true, rect = true }
local fonts = { sans = true, serif = true, mono = true }
function S.key(v)
	return type(v) == "string" and #v <= 32 and v:match("^[a-z][a-z0-9_]+$") and not WalletStudio.kinds[v]
end
function S.int(v, lo, hi)
	return type(v) == "number" and math.tointeger(v) and v >= lo and v <= hi
end
local function stringOk(v, max)
	return type(v) == "string" and #v <= max and utf8.len(v) and not v:find("%c")
end
function S.clean(d, hasAsset)
	if
		type(d) ~= "table"
		or not S.key(d.key)
		or not stringOk(d.title, 96)
		or not d.title:find("%S")
		or not S.int(d.days, 1, 3650)
		or (d.stock ~= "licence" and d.stock ~= "paper")
		or type(d.layers) ~= "table"
	then
		return
	end
	local n = #d.layers
	if n > 24 then
		return
	end
	for i in pairs(d.layers) do
		if not S.int(i, 1, n) then
			return
		end
	end
	local out = { key = d.key, title = d.title, stock = d.stock, days = d.days, layers = {} }
	for i = 1, n do
		local a = d.layers[i]
		if
			type(a) ~= "table"
			or not types[a.type]
			or not S.int(a.x, 0, 990)
			or not S.int(a.y, 0, 615)
			or not S.int(a.w, 10, 1000 - a.x)
			or not S.int(a.h, 10, 625 - a.y)
			or not S.int(a.opacity, 0, 100)
			or not S.int(a.size, 8, 110)
			or not fonts[a.font]
			or type(a.color) ~= "string"
			or not a.color:match("^#%x%x%x%x%x%x$")
		then
			return
		end
		local v = {
			type = a.type,
			x = a.x,
			y = a.y,
			w = a.w,
			h = a.h,
			opacity = a.opacity,
			size = a.size,
			font = a.font,
			color = a.color,
			bold = a.bold == true,
		}
		if a.type == "image" or a.type == "photo" then
			if a.light ~= nil and not S.int(a.light, 40, 160) then
				return
			end
			v.light = a.light or 100
		end
		if a.type == "text" then
			if not stringOk(a.value, 192) then
				return
			end
			v.value = a.value
		elseif a.type == "field" then
			if not S.fields[a.value] then
				return
			end
			v.value = a.value
		elseif a.type == "image" then
			if not S.int(a.value, 1, 512) or not hasAsset(a.value) then
				return
			end
			v.value = a.value
		end
		out.layers[i] = v
	end
	return out
end
