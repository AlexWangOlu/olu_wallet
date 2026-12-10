-- Serial provenance is private. Neither the verdict nor the price tier travels with the item.
WalletCredentials = {}
local C = WalletCredentials
local prefix = "credential:stock:v1:"
local function row(serial)
    if type(serial) ~= "string" or #serial > 32 or not serial:match("^WS%d+$") then
        return
    end
    local raw = GetResourceKvpString(prefix .. serial)
    return raw and json.decode(raw)
end
local function fingerprint(r)
    return json.encode({
        r.kind or "",
        r.first or "",
        r.last or "",
        r.number or "",
        r.birth or "",
        r.issued or "",
        r.owner or "",
        r.photoId or "",
        r.expiry or "",
        r.sex or "",
        r.status or "",
        r.vehicleClass or "",
        r.endorsements or "",
        r.height or "",
        r.weight or "",
        r.hair or "",
        r.eyes or "",
    })
end
-- Pick distinct printed areas once. Strength controls visibility, while the
-- selected areas, ink faults and directions vary independently per card.
local strengths = {{8,16}, {2,4}, {0.4,1.0}}
local function impression(tier, area)
    local range = strengths[tier]
    local amount = math.random(range[1]*10, range[2]*10)/10
    local effects = area == 'portrait' and {'split','tilt','crop','band'} or {'double','shift','skew','fade'}
    return {
        effect = effects[math.random(#effects)], amount = amount,
        direction = math.random(2)==1 and -1 or 1, position = math.random(16,84)/100,
        vertical = math.random(2)==1,
    }
end
local function sampleStock(r, tier)
    local front = r.kind=='social' and {'349:200','349:220','349:265','349:346','349:377'}
        or {'278:106','277:188','277:215','248:239','248:257','29:396','351:413'}
    if r.birth and r.kind~='social' then front[#front+1]='290:284' end
    local marks = {}
    -- A rough print always has at least one conspicuous fault on its face.
    if r.kind~='social' then front[#front+1]='portrait' end
    if tier==1 then
        local first = r.kind~='social' and math.random(2)==1 and #front or math.random(#front)
        local area = table.remove(front,first)
        marks[area]=impression(tier,area)
    end
    for _,area in ipairs({'backHolder','backRef','backCaption','backTitle'}) do front[#front+1]=area end
    local count = tier==1 and math.random(2,4) or tier==2 and math.random(1,2) or 1
    for _=1,count do
        local area = table.remove(front,math.random(#front))
        marks[area] = impression(tier,area)
    end
    return marks
end
local function legacyTier(marks)
    if not marks then return 3 end
    if marks.print then return math.abs(marks.print.warp)>10 and 1 or 2 end
    for _,mark in pairs(marks) do
        if math.abs(mark.x or 0)>=8 or math.abs(mark.y or 0)>=6 or math.abs(mark.skew or 0)>=.19
            or math.abs((mark.size or 1)-1)>=.17 then return 1 end
    end
    return 2
end
function C.prices()
    return StudioRegistry.db.pressPrices or WalletCredentialDesk.prices
end
function C.register(serial, r, tier)
    SetResourceKvp(prefix..serial, json.encode({
        signature=fingerprint(r), issued=tier==nil, printVersion=2,
        marks=tier and sampleStock(r,tier) or nil,
    }))
end
function C.surface(serial, r)
    local v = row(serial)
    local copy = table.clone(r)
    copy.printRef=type(serial)=="string" and serial:match("^WS%d+$") or nil
    copy.lang=WalletLanguage
    if v and v.issued == false and v.printVersion ~= 2 then
        v.marks = sampleStock(r, legacyTier(v.marks))
        v.printVersion = 2
        SetResourceKvp(prefix..serial, json.encode(v))
    end
    copy.impressions = v and v.marks or nil
    return copy
end
-- Pre-ledger stock has an immutable server journal entry, not just an item label.
local function legacy(serial,r)
    if type(serial)~='string' or not serial:match('^WS%d+$') or not r.owner or not r.first or not WalletStudio.kinds[r.kind] then return end
    local name=(r.first or '')..' '..(r.last or '')..' · '..serial
    local action=WalletL('issue')..' '..WalletStudio.kinds[r.kind].label
    for _,entry in ipairs(StudioRegistry.db.history or {}) do
        local subject=entry.subject or ''
        if (entry.action==action or entry.action=='签发'..WalletStudio.kinds[r.kind].label) and
            (subject==name or subject:sub(1,#name+4)==name..' · ') and entry.at and os.date('!%Y-%m-%d',entry.at)==r.issued and
            (not r.photoId or r.photoId=='P'..serial:sub(3)) then
            C.register(serial,r,nil);return row(serial)
        end
    end
end
function C.result(serial, r)
    local v = row(serial) or legacy(serial,r)
    return {
        status = not v and "unknown" or v.issued and v.signature == fingerprint(r) and "valid" or "reject",
        kind = r.kind,
        name = table.concat({ r.first or "", r.last or "" }, " "),
        number = r.kind == "social" and ("••• " .. tostring(r.number):sub(-4)) or r.number,
        birth = r.birth,
        issued = r.issued,
        expiry = r.expiry,
    }
end
local busy, last = {}, {}
local function alias(v)
    return type(v) == "string" and #v <= 96 and utf8.len(v) and utf8.len(v) <= 24 and not v:find("%c") and v:match("%S")
end
lib.callback.register("olu_wallet:press:prices", function(src, station)
    if StudioRegistry.present(src, station, "press") then return C.prices() end
end)
lib.callback.register("olu_wallet:press:buy", function(src, station, tier, kind, first, lastName, quotedPrice)
    if
        busy[src]
        or (last[src] or 0) > GetGameTimer()
        or math.type(tier) ~= "integer"
        or tier < 1 or tier > 3
        or not WalletStudio.kinds[kind]
        or not alias(first)
        or not alias(lastName)
    then
        return false
    end
    local p = StudioRegistry.present(src, station, "press")
    if not p then
        return false
    end
    local price = C.prices()[tier]
    if not price then return false end
    if quotedPrice ~= nil and quotedPrice ~= price then return false, "press_price_changed" end
    busy[src] = true
    last[src] = GetGameTimer() + 1800
    local charged = false
    local ok, done = xpcall(function()
        if
            not WalletItems:CanCarryItem(src, WalletStudio.kinds[kind].item, 1)
            or not WalletFramework.debit(src, WalletBoutique.account, price)
        then
            return false
        end
        charged = true
        local result = StudioRegistry.issue(
            { target = src, cid = p.citizenid, kind = kind },
            StudioRegistry.name(p),
            nil,
            { tier = tier, first = first, last = lastName }
        )
        if result.ok then
            charged = false
        end
        return result.ok
    end, debug.traceback)
    if charged then
        local success, refund = pcall(WalletFramework.credit, src, WalletBoutique.account, price)
        if not success or not refund then
            print("[olu_wallet] Review press refund for player " .. src)
        end
    end
    busy[src] = nil
    if not ok then
        print("[olu_wallet] press: " .. tostring(done))
    end
    return ok and done == true
end)
AddEventHandler("playerDropped", function()
    busy[source] = nil
    last[source] = nil
end)
