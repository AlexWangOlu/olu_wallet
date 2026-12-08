-- Shared server-only issuance service. Never accept portrait, owner, status or serial from NUI.
local S,C=StudioRegistry,WalletStudio
local db=S.db
local function no(error) return {ok=false,error=error} end
local issuing=false
local function commit(a,actor,office,order)
    local kind=C.kinds[a.kind];if not kind then return no(WalletL('unsupported_document_type')) end
    local p=WalletIdentity(a.target);if not p or p.citizenid~=a.cid then return no(WalletL('holder_left_or_changed_character')) end
    local photo=a.kind~='social' and GetResourceKvpString('studio:latest:'..p.citizenid)
    local ox=WalletItems
    local record=WalletRecord(a.target,a.kind,{issued=os.date('!%Y-%m-%d'),status='ACTIVE'})
    if not record then return no(WalletL('character_record_unavailable')) end
    local seq=db.sequence+1;local serial='WS'..seq
    if photo then record.photoId='P'..seq;record.photoFilter=GetResourceKvpString('studio:filter:'..p.citizenid) or 'original' end
    if order then record.first,record.last=order.first,order.last end
    local meta={oluDocument=record,oluDocumentId=serial,citizenid=p.citizenid,firstname=record.first,lastname=record.last}
    if not ox:CanCarryItem(a.target,kind.item,1,meta) or not ox:AddItem(a.target,kind.item,1,meta) then return no(WalletL('inventory_full_or_item_unavailable')) end
    if photo then SetResourceKvp('studio:issued-photo:'..record.photoId,photo) end
    WalletCredentials.register(serial,record,order and order.tier)
    if order then db.sequence=seq;S.log(actor,'Print',serial);return {ok=true,serial=serial} end
    db.sequence=seq;db.counts[a.kind]=db.counts[a.kind]+1
    local date=os.date('!%Y-%m-%d');db.daily[date]=(db.daily[date] or 0)+1
    local cutoff=os.date('!%Y-%m-%d',os.time()-7*86400);for day in pairs(db.daily) do if day<cutoff then db.daily[day]=nil end end
    S.log(actor,WalletL('issue')..' '..kind.label,S.name(p)..' · '..serial..(office and (' · '..office) or ''))
    TriggerEvent('olu_wallet:studio:issued',a.target,a.kind,serial)
    return {ok=true,serial=serial}
end
function S.issue(a,actor,office,order)
    if issuing then return no(WalletL('processing_try_again_shortly')) end
    issuing=true;local ok,result=xpcall(commit,debug.traceback,a,actor,office,order);issuing=false
    if not ok then print('[walletstudio] '..result);return no(WalletL('action_incomplete_check_and_try_again')) end
    return result
end
