WalletFlow={version=0};local F=WalletFlow
AddEventHandler('ox_inventory:updateInventory',function() F.version=F.version+1 end)
local names={state=WalletL('state_id'),driver=WalletL('driver_license'),social=WalletL('social_security_card_59')}
function F.read(s)
    s.version=F.version;s.refreshAt=GetGameTimer()+90000
    if not s.slot then return {docs={},loose={},cash=0} end
    local v=lib.callback.await('olu_wallet:open',false,s.slot,s.snapshot and s.snapshot.id)
    if v and v.name=='olu_'..s.kind..'_wallet' then return v end
end
function F.visible(s,k)
    local kind=WalletDocs.kind(k);if kind then return s.snapshot.docs[kind]~=nil end
    return k.category~='cash' or s.snapshot.cash>0
end
function F.paint(s)
    for i,k in ipairs(s.design.slots) do
        SetEntityVisible(s.cards[i],k.category~='cash' and F.visible(s,k),false)
    end
    if s.money then SetEntityVisible(s.money.native,s.snapshot.cash>0,false) end
end
local function notify(msg,ok) lib.notify({description=msg,type=ok and 'success' or 'inform'}) end
local function dialog(s,title,fields)
    if s.closed then return end
    s.dialog=true;s.deadline=GetGameTimer()+120000
    local result=lib.inputDialog(title,fields)
    s.dialog=nil;s.deadline=GetGameTimer()+12000
    if not s.closed and not s.exit then return result end
end
function F.act(s,op,kind)
    local v=s.snapshot;local key,amount,target=kind,nil,nil
    if op=='pack' then
        local opts={};for _,item in ipairs(v.loose) do opts[#opts+1]={value=tostring(item.slot),label=(WalletL('s_inventory_d_s')):format(names[item.kind],item.slot,item.holder or '')} end
        if #opts==0 then notify(WalletL('no_eligible_documents_each_document_type_has_one_slot'));return end
        local r=dialog(s,WalletL('insert_from_inventory'),{{type='select',label=WalletL('choose_document'),options=opts,required=true}});if not r then return end;key=tonumber(r[1])
    elseif op=='give' or op=='drop' then
        local fields={{type='number',label=(WalletL('amount_on_hand_d')):format(v.cash),required=true,min=1,max=v.cash,default=1,precision=0}}
        if op=='give' then
            local opts={};for _,p in ipairs(lib.getNearbyPlayers(GetEntityCoords(PlayerPedId()),2.5,false)) do
                local id=GetPlayerServerId(p.id);opts[#opts+1]={value=tostring(id),label=('%s · #%d'):format(GetPlayerName(p.id),id)}
            end
            if #opts==0 then notify(WalletL('no_players_within_2_5_metres'));return end
            fields[2]={type='select',label=WalletL('recipient'),options=opts,required=true,default=opts[1].value}
        end
        local r=dialog(s,op=='give' and WalletL('confirm_cash_transfer') or WalletL('drop_this_cash_on_the_ground'),fields);if not r then return end
        amount,target=tonumber(r[1]),tonumber(r[2])
    end
    if IsEntityDead(PlayerPedId()) then return end
    if op=='drop' then s.throwAmount=amount;return true end -- submit after stowing the wallet
    local ok,why=lib.callback.await('olu_wallet:act',false,v.token,op,key,amount,target)
    if s.closed and op~='inspect' then return end
    if not ok then notify(why or WalletL('action_incomplete'));return end
    if op~='inspect' then notify(why or ({pack=WalletL('document_stored'),withdraw=WalletL('document_returned_to_inventory'),give=WalletL('cash_delivered'),drop=WalletL('cash_dropped_ready_for_pickup')})[op],true) end
    return true
end
-- Cosmetics only: cancelling the animation never changes the committed transaction.
function F.cashGesture(op,ped)
    local dict,clip='mp_common','givetake1_a'
    if not pcall(lib.requestAnimDict,dict,2000) or IsEntityDead(ped) then return end
    TaskPlayAnim(ped,dict,clip,3.,-3.,950,48,0.,false,false,false);RemoveAnimDict(dict)
end

function F.throwCash(s)
    if not WalletThrow.prepare() then WalletThrow.release();return notify(WalletL('action_incomplete')) end
    local ran,ok,msg=pcall(lib.callback.await,'olu_wallet:act',false,s.snapshot.token,'drop',nil,s.throwAmount)
    WalletThrow.release()
    notify(ran and (msg or (ok and WalletL('cash_dropped_ready_for_pickup') or WalletL('action_incomplete'))) or WalletL('action_incomplete'),ran and ok)
end
