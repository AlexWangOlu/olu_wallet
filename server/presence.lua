-- Only a small presence revision is replicated. A viewer entering scope fetches an authorised
-- cosmetic snapshot (no item metadata, character records, documents, cash or action tickets).
local live,serial,throttle={},0,{};local key='olu:walletView';local ox=exports.ox_inventory
local function clear(src)
    local s=live[src];live[src]=nil;if GetPlayerName(src) then Player(src).state:set(key,false,true);if s and s.stowing then Player(src).state:set('olu:walletStow',false,true) end end
end
local function item(src,s)
    local w=ox:GetSlot(src,s.slot);local p=GetPlayerPed(src);return w and p~=0 and GetEntityHealth(p)>0 and w.name==s.name and w.metadata.oluWalletId==s.id and w
end
RegisterNetEvent('olu_wallet:view:start',function(slot,id)
    local src=source;if type(slot)~='number' or slot%1~=0 or slot<1 or slot>200 or type(id)~='string' or #id>32 then return end
    local now=GetGameTimer();if now<(throttle[src] or 0) then return end;throttle[src]=now+350
    local w=ox:GetSlot(src,slot);local kind=w and WalletAtelier.items[w.name];if not kind or w.metadata.oluWalletId~=id then return end
    serial=serial+1;local s={rev=serial,kind=kind,slot=slot,name=w.name,id=id,untilMs=now+125000,opened=false};if not item(src,s) then return end
    live[src]=s;Player(src).state:set(key,s.rev,true)
end)
RegisterNetEvent('olu_wallet:view:stow',function(id)
    local src=source;local s=live[src];if s and s.id==id and not s.stowing and item(src,s) then
        s.stowing=true;Player(src).state:set('olu:walletStow',s.rev,true)
    end
end)
RegisterNetEvent('olu_wallet:view:pose',function(id,opened)local s=live[source];if s and s.id==id and type(opened)=='boolean' and s.opened~=opened and GetGameTimer()>(s.last or 0)+180 then s.last=GetGameTimer();s.opened=opened;Player(source).state:set(key,opened and -s.rev or s.rev,true) end end)
RegisterNetEvent('olu_wallet:view:end',function(id)local s=live[source];if s and s.id==id then clear(source) end end)
lib.callback.register('olu_wallet:view:look',function(src,owner,rev)
    if type(owner)~='number' or owner==src then return end;local s=live[owner];if not s or s.rev~=rev or GetPlayerRoutingBucket(src)~=GetPlayerRoutingBucket(owner) then return end
    local me=GetPlayerPed(src);local w=item(owner,s);if not w or me==0 or #(GetEntityCoords(me)-GetEntityCoords(GetPlayerPed(owner)))>13. then return end
    return {kind=s.kind,finish=WalletAtelier.validate(s.kind,w.metadata.oluFinish) or WalletAtelier.defaults(s.kind)}
end)
CreateThread(function()while true do Wait(1100);for src,s in pairs(live)do if GetGameTimer()>s.untilMs or not item(src,s) then clear(src) end end end end)
AddEventHandler('playerDropped',function()live[source]=nil;throttle[source]=nil end)
AddEventHandler('onResourceStop',function(r)if r==GetCurrentResourceName() then for src in pairs(live)do clear(src)end end end)
