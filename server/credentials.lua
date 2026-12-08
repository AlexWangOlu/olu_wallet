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
function C.register(serial, r, tier)
    local marks = {}
    if tier == 1 or tier == 2 then
        -- Only choose ink that is actually printed. Preserve the sampled marks in
        -- the ledger: turning over, trading or reconnecting must not reroll stock.
        local pool = r.kind == 'social' and {'349:200','349:220','349:265','349:346','349:377'}
            or {'278:106','277:188','277:215','248:239','248:257','29:396','351:413'}
        if r.birth and r.kind~='social' then pool[#pool+1]='290:284' end
        for _=1,(tier==1 and math.random(2,4) or math.random(1,2)) do
            local key=table.remove(pool,math.random(#pool));local sign=math.random(2)==1 and -1 or 1
            local mark={x=0,y=0,skew=0,size=1};local effect=math.random(4)
            if effect==1 then mark.y=sign*(tier==1 and math.random(6,12) or math.random(1,2))
            elseif effect==2 then mark.size=1+sign*(tier==1 and math.random(18,32) or math.random(4,9))/100
            elseif effect==3 then mark.skew=sign*(tier==1 and math.random(20,34) or math.random(4,9))/100
            else mark.serif=true;mark.heavy=true;mark.x=sign*(tier==1 and 8 or 1) end
            marks[key]=mark
        end
        if math.random(3)==1 then marks.reverse={digit=math.random(1,9)} end
    end
    SetResourceKvp(
        prefix .. serial,
        json.encode({ signature = fingerprint(r), issued = tier == nil, marks = next(marks) and marks or nil })
    )
end
function C.surface(serial, r)
    local v = row(serial)
    local copy = table.clone(r)
    copy.printRef=type(serial)=="string" and serial:match("^WS%d+$") or nil
    copy.lang=WalletLanguage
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
lib.callback.register("olu_wallet:press:buy", function(src, station, tier, kind, first, lastName)
    if
        busy[src]
        or (last[src] or 0) > GetGameTimer()
        or math.type(tier) ~= "integer"
        or not WalletCredentialDesk.prices[tier]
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
    busy[src] = true
    last[src] = GetGameTimer() + 1800
    local price = WalletCredentialDesk.prices[tier]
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
