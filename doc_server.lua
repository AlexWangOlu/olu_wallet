local function socialNumber(cid)
    local key='ssn:'..cid;local n=GetResourceKvpInt(key)
    if n==0 then
        n=GetResourceKvpInt('ssn:next')+1;assert(n<=99999999,'RP registry exhausted')
        SetResourceKvpInt('ssn:next',n);SetResourceKvpInt(key,n)
    end
    local digits=('9%08d'):format(n)
    return 'SA-'..digits:sub(1,3)..'-'..digits:sub(4,5)..'-'..digits:sub(6)
end
-- Packed identity belongs to the item, never to the next wallet holder.
function WalletIdentity(src) local p=exports.qbx_core:GetPlayer(src);return p and p.PlayerData end
function WalletRecord(src,kind,m)
    if m.oluDocument and m.oluDocument.kind==kind then return m.oluDocument end
    local p=WalletIdentity(src);if not p then return end
    local id=m.citizenid or m.citizenId or (not (m.firstname or m.firstName) and p.citizenid)
    local c=id==p.citizenid and p.charinfo or {}
    local status=m.status
    if not status and kind~="social" and id==p.citizenid then
        status=((p.metadata or {}).licences or {})[kind=="driver" and "driver" or "id"] and "ACTIVE" or "NOT ISSUED"
    end
    return {kind=kind,owner=id,first=m.firstname or m.firstName or c.firstname,last=m.lastname or m.lastName or c.lastname,
        birth=kind~='social' and (m.birthdate or m.dob or c.birthdate) or nil,sex=m.sex or ({[0]='M',[1]='F'})[tonumber(m.gender or c.gender)],
        number=m.number or (kind=='social' and m.ssn) or m.cardId or (kind=='social' and (id and socialNumber(id) or '—') or ((kind=='driver' and 'SA-D / ' or 'SA-I / ')..(id or '—'))),
        expiry=m.expiry or m.expires,vehicleClass=m.vehicleClass or m.class,issued=m.issued,status=status,endorsements=m.endorsements,
        height=m.height,weight=m.bodyWeight,hair=m.hair,eyes=m.eyes}
end
