-- Single-use action tickets bind an ox slot, wallet instance and the contents the user saw.
local ox=WalletItems
local wallets=WalletAtelier.items
local kinds={id_card='state',driver_license='driver',social_security_card='social'}
local tickets,busy={},{}
local function uid() local n=GetResourceKvpInt('wallet:sequence')+1;SetResourceKvpInt('wallet:sequence',n);return 'OW'..n end
local function usable(src)
    local ped=GetPlayerPed(src);return ped~=0 and GetEntityHealth(ped)>0 and not Player(src).state.invBusy and not Player(src).state.isDead
end
local function integer(n) return type(n)=='number' and math.tointeger(n) and n>0 and n<2147483647 end
local function wallet(src,slot,id)
    if not integer(slot) then return end
    local w=ox:GetSlot(src,slot);if w and wallets[w.name] and (not id or w.metadata.oluWalletId==id) then return w end
end
local function snapshot(src,slot,id)
    local w=wallet(src,slot,id);if busy[src] or not w or not usable(src) then return end
    local m=w.metadata
    if not m.oluWalletId then m.oluWalletId=uid();ox:SetMetadata(src,slot,m) end
    local p=WalletIdentity(src);if not p then return end
    local token=lib.string.random('................');local t={slot=slot,id=m.oluWalletId,token=token,untilMs=GetGameTimer()+300000,loose={},entries={}}
    local s={slot=slot,id=t.id,name=w.name,finish=m.oluFinish,token=token,docs={},loose={},cash=ox:Search(src,'count','money') or 0}
    for kind,e in pairs(m.oluDocuments or {}) do
        t.entries[kind]=e.id;local r=WalletCredentials.surface(e.metadata.oluDocumentId,e.record);r.portrait=r.photoId and StudioRegistry.portrait(r);r.selfPortrait=not r.photoId and r.owner==p.citizenid;r.owner=nil;s.docs[kind]=r
    end
    for i,item in pairs(ox:GetInventoryItems(src) or {}) do
        local k=kinds[item.name];local slotId=tonumber(item.slot or i)
        if k and integer(slotId) and not s.docs[k] then
            t.loose[slotId]={name=item.name,metadata=lib.table.deepclone(item.metadata)}
            s.loose[#s.loose+1]={slot=slotId,kind=k,label=item.metadata.label or item.label,holder=item.metadata.lastname or item.metadata.lastName}
        end
    end
    tickets[src]=t;return s
end
lib.callback.register('olu_wallet:open',snapshot)
local function face(src,name,id,record,serial)
    local p=WalletIdentity(src);local r=WalletCredentials.surface(serial,record);r.portrait=r.photoId and StudioRegistry.portrait(r);local subject=not r.photoId and p and r.owner==p.citizenid and src or nil;r.owner=nil
    return {name=name,metadata={cardId=id,record=r,subject=subject}}
end
local function resolve(src,a)
    if type(a)~='table' or type(a.id)~='string' then return end
    if a.loose then
        local item=integer(a.slot) and ox:GetSlot(src,a.slot)
        if not item or item.name~=a.name or not kinds[item.name] or item.count~=a.count then return end
        if not lib.table.matches(item.metadata,a.metadata) then return end
        return face(src,item.name,a.id,a.record,item.metadata.oluDocumentId)
    end
    local w=wallet(src,a.slot,a.id);local e=w and (w.metadata.oluDocuments or {})[a.kind]
    if not e or e.id~=a.entry then return end
    return face(src,e.name,e.id,e.record,e.metadata.oluDocumentId)
end
exports('resolveForInspect',resolve)

-- Local server event from ox's verified use lifecycle; never trust client-supplied card data.
AddEventHandler(WalletProviders.inventory and 'ox_inventory:usedItem' or 'olu_wallet:pocket:used',function(src,name,slot,usedMetadata)
    if (WalletProviders.inventory and GetConvarInt('olu_wallet:looseReader',1)==0) then return end
    local kind=kinds[name];if not kind or busy[src] or not integer(slot) or not usable(src) then return end
    local item=ox:GetSlot(src,slot)
    if not item or item.name~=name or not lib.table.matches(item.metadata,usedMetadata or {}) then return end
    local m=lib.table.deepclone(item.metadata);local record=WalletRecord(src,kind,m);if not record then return end
    local id=m.oluDocumentId or uid()
    if item.count==1 and (not m.oluDocumentId or not m.oluDocument) then
        m.oluDocumentId=id;m.oluDocument=record;ox:SetMetadata(src,slot,m)
    end
    -- Do not stamp a single identity onto every card in a legacy stack.
    local address={loose=true,slot=slot,name=name,id=id,count=item.count,metadata=m,record=record}
    if not WalletInspect.open(src,name,address) then
        TriggerClientEvent('olu_wallet:notice',src,{type='inform',description=WalletL('inspection_unavailable_put_away_the_document_first')})
    end
end)
local function closeTo(src,dst)
    return integer(dst) and dst~=src and GetPlayerName(dst) and usable(dst) and GetPlayerRoutingBucket(src)==GetPlayerRoutingBucket(dst)
        and Player(src).state.instance==Player(dst).state.instance
        and #(GetEntityCoords(GetPlayerPed(src))-GetEntityCoords(GetPlayerPed(dst)))<=2.5
end
local function act(src,token,op,key,amount,target)
    local t=tickets[src];if not t or t.token~=token then return false,WalletL('wallet_state_changed_please_reopen_the_editor') end
    tickets[src]=nil
    local w=wallet(src,t.slot,t.id);if not w or GetGameTimer()>t.untilMs or not usable(src) then return false,WalletL('wallet_moved_or_request_expired') end
    local m=w.metadata;local docs=m.oluDocuments or {};local e=type(key)=='string' and docs[key]
    if op=='finish' then
        local v=WalletAtelier.validate(wallets[w.name],key);if not v then return false,WalletL('invalid_customization') end
        if lib.table.matches(v,WalletAtelier.defaults(wallets[w.name])) then m.oluFinish=nil else m.oluFinish=v end;ox:SetMetadata(src,t.slot,m)
    elseif op=='pack' then
        if type(key)=='string' and key:match('^%d+$') then key=tonumber(key) end
        local expect=integer(key) and t.loose[key];local item=expect and ox:GetSlot(src,key);local kind=item and kinds[item.name]
        if not expect then return false,WalletL('that_inventory_slot_cannot_be_inserted_select_it_again') end
        if not kind or item.name~=expect.name or not lib.table.matches(item.metadata,expect.metadata) then return false,WalletL('document_moved_or_changed_select_it_again') end
        if docs[kind] then return false,WalletL('this_document_type_is_already_stored_remove_the_original_fir') end
        local meta=lib.table.deepclone(item.metadata);local record=WalletRecord(src,kind,meta);if not record then return false,WalletL('character_unavailable') end
        local entry={id=uid(),name=item.name,metadata=meta,record=record}
        if not ox:RemoveItem(src,item.name,1,item.metadata,key,false,true) then return false,WalletL('document_not_found') end
        docs[kind]=entry;m.oluDocuments=docs;ox:SetMetadata(src,t.slot,m)
    elseif op=='withdraw' or op=='inspect' then
        if not e or t.entries[key]~=e.id then return false,WalletL('document_not_in_this_slot') end
        if op=='inspect' then
            local ok=WalletInspect.open(src,e.name,{slot=t.slot,id=t.id,kind=key,entry=e.id});return ok==true,WalletL('inspection_unavailable')
        end
        local meta=lib.table.deepclone(e.metadata);meta.oluDocument=e.record
        if not ox:CanCarryItem(src,e.name,1,meta) or not ox:AddItem(src,e.name,1,meta) then return false,WalletL('inventory_full_91') end
        docs[key]=nil;m.oluDocuments=docs;ox:SetMetadata(src,t.slot,m)
    elseif op=='give' or op=='drop' then
        if not integer(amount) or (ox:Search(src,'count','money') or 0)<amount then return false,WalletL('invalid_amount_or_insufficient_cash') end
        if op=='give' and (not closeTo(src,target) or not ox:CanCarryItem(target,'money',amount)) then return false,WalletL('recipient_moved_away_is_busy_or_has_no_room') end
        if op=='drop' and GetPlayerRoutingBucket(src)~=0 then return false,WalletL('cash_cannot_be_dropped_in_this_instance') end
        local landings
        if op=='drop' then
            local ped=GetPlayerPed(src);local pos=GetEntityCoords(ped);local heading=GetEntityHeading(ped)
            local instance=Player(src).state.instance;local ident=WalletIdentity(src);local identity=ident and ident.citizenid
            landings={}
            WalletScatter.place(amount,function(_,offset,dist)
                local a=math.rad(heading+offset)
                landings[#landings+1]=pos+vector3(-math.sin(a)*dist,math.cos(a)*dist,-.85);return true
            end)
            for _,id in ipairs(GetPlayers()) do
                local viewer=tonumber(id);local other=GetPlayerPed(viewer)
                if other~=0 and GetPlayerRoutingBucket(viewer)==0 and Player(viewer).state.instance==instance and #(GetEntityCoords(other)-pos)<40 then
                    TriggerClientEvent('olu_wallet:cash:flight',viewer,src,landings)
                end
            end
            Wait(1560) -- winding up + last note's flight; no money is removed during this wait
            local current=WalletIdentity(src);if not identity or not current or current.citizenid~=identity or GetPlayerPed(src)~=ped or not usable(src)
                or GetPlayerRoutingBucket(src)~=0 or Player(src).state.instance~=instance or not wallet(src,t.slot,t.id) then return false,WalletL('wallet_moved_or_request_expired') end
        end
        -- Debit exact slots: loose cash can span the pocket and equipment slot 68.
        -- Restore the same slots/metadata if creation or credit fails (even with full pockets).
        local removed,left={},amount
        local function refund(spent)
            spent=spent or 0
            for _,part in ipairs(removed) do
                local keep=math.min(spent,part.count);spent=spent-keep
                if part.count>keep then assert(ox:AddItem(src,'money',part.count-keep,part.metadata,part.slot),'cash rollback failed') end
            end
        end
        for i,item in pairs(ox:GetInventoryItems(src) or {}) do
            if item.name=='money' then
                local take=math.min(left,item.count)
                if not ox:RemoveItem(src,'money',take,item.metadata,i,false,true) then refund();return false,WalletL('cash_moved') end
                removed[#removed+1]={slot=i,metadata=item.metadata,count=take};left=left-take
                if left==0 then break end
            end
        end
        if left~=0 then refund();return false,WalletL('insufficient_cash') end
        local success,result=pcall(function()
            if op=='give' then return ox:AddItem(target,'money',amount) end
            local instance=Player(src).state.instance;local i=0
            return WalletScatter.place(amount,function(share)
                i=i+1;local spot=landings[i]
                return ox:CustomDrop('Cash',{{'money',share}},spot,nil,nil,instance,joaat('prop_cash_pile_01'))
            end)
        end)
        if success and op=='drop' and result>0 and result<amount then
            refund(result);return true,WalletL('cash_partial'):format(result,amount-result)
        end
        if not success or not result or result==0 then refund();return false,WalletL('action_failed_cash_refunded') end
    else return false,WalletL('unknown_action') end
    return true
end
lib.callback.register('olu_wallet:act',function(src,...)
    if busy[src] then return false,WalletL('wallet_busy') end
    busy[src]=true;local ran,ok,msg=pcall(act,src,...);busy[src]=nil
    if not ran then print('[olu_wallet] transaction error: '..tostring(ok));return false,WalletL('wallet_action_incomplete_check_your_inventory') end
    return ok,msg
end)
AddEventHandler('playerDropped',function() tickets[source]=nil;busy[source]=nil end)
