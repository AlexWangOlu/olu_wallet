local B=WalletBoutique;local clerk,desk,blip,point,site;local generation=0;local version=0;local option='olu_wallet:boutique:talk'
B.busy=function()return desk~=nil end
local function close(s)
    if not s or desk~=s then return end;desk=nil;WalletHints.show('shop',nil);WalletStudioCamera.release(s);if s.focus then SetNuiFocus(false,false) end;SendNUIMessage({boutique='close'})
end
local function leave()
    version=version+1;close(desk);if clerk and DoesEntityExist(clerk) then if not WalletProviders.target or GetResourceState('ox_target')=='started' then WalletTarget:removeLocalEntity(clerk,option) end;DeleteEntity(clerk) end;clerk=nil
end
local function owned()
    local rows={};for k,it in pairs(WalletClientItems:GetPlayerItems() or {})do local id=WalletAtelier.items[it.name];if id then rows[#rows+1]={kind=id,slot=it.slot or k} end end;table.sort(rows,function(a,b)return a.slot<b.slot end);return rows
end
local function talk()
    for _=1,8 do if not IsNuiFocused() then break end;Wait(25) end
    if desk or not clerk or IsNuiFocused() or not IsGameplayCamRendering() or exports.olu_wallet:isViewingWallet() then return end
    local s={actor=clerk,ped=PlayerPedId(),ends=GetGameTimer()+115000};desk=s
    local ran,err=xpcall(function()local key=lib.callback.await('olu_wallet:boutique:enter',false);if desk~=s then return end;if not key or IsNuiFocused() then return close(s) end;s.key=key;WalletStudioCamera.dialogue(s);s.focus=true;SetNuiFocus(true,true);SendNUIMessage({boutique='enter',session=s.key,lang=GetConvar('olu_wallet:locale','en'),title=site.name,order=B.order,prices=B.prices,styles=WalletAtelier.styles,owned=owned()}) end,debug.traceback)
    if not ran then close(s);print('[wallet boutique] '..err) end
end
RegisterNUICallback('boutiqueHints',function(b,cb)
    if type(b)=='table' and type(b.revision)=='number' and desk and desk.key==b.session and (not desk.hintRevision or b.revision>desk.hintRevision) then
        desk.hintRevision=b.revision
        if b.step=='talk' then WalletHints.show('shop','merchant','chooseUI exitUI')
        elseif b.step=='catalog' then WalletHints.show('shop','shopping','chooseUI returnUI')
        else WalletHints.show('shop',nil) end
    end
    cb(true)
end)
local function sync(row)
    generation=generation+1;site=row;blip=WalletMap.apply(blip,row)
    local p=row and row.pos;local coords=p and vector3(p.x,p.y,p.z)
    if point and row and row.active and point.coords==coords and point.heading==p.h then return end
    if point then leave();point:remove();point=nil end
    if not row or not row.active then return end
    point=lib.points.new({coords=coords,heading=p.h,distance=40,onExit=leave,onEnter=function()
    local v=version;CreateThread(function()local m=joaat(B.model);if not pcall(lib.requestModel,m,4500) then return end;if version==v then clerk=CreatePed(4,m,p.x,p.y,p.z-1.,p.h,false,false);if clerk~=0 then SetEntityAsMissionEntity(clerk,true,true);FreezeEntityPosition(clerk,true);SetEntityInvincible(clerk,true);SetBlockingOfNonTemporaryEvents(clerk,true);WalletTarget:addLocalEntity(clerk,{{name=option,label=WalletL('speak_to_the_leather_merchant'),icon='fa-solid fa-bag-shopping',distance=2.4,onSelect=function()CreateThread(talk)end}}) end end;SetModelAsNoLongerNeeded(m) end)
end})
end
RegisterNetEvent('olu_wallet:boutique:site',sync)
CreateThread(function()local g=generation;local row=lib.callback.await('olu_wallet:boutique:site',false);if g==generation then sync(row) end end)
RegisterNUICallback('boutiqueExit',function(_,cb)close(desk);cb(true)end)
RegisterNUICallback('boutiqueDIY',function(b,cb)
    local s=desk;local slot=tonumber(b.slot)
    if not s or s.busy then return cb(false) end
    for _,it in ipairs(owned()) do
        if it.slot==slot and it.kind==b.kind then
            s.busy=true;close(s)
            -- Acknowledge the actual handoff, not merely a queued local event.
            return cb(WalletAtelier.enterFromShop(slot))
        end
    end
    lib.notify({description=WalletL('the_wallet_has_moved_speak_to_the_clerk_again'),type='error'});cb(false)
end)
RegisterNUICallback('boutiqueBuy',function(b,cb)local s=desk;if not s or s.busy or not B.prices[b.kind] then return cb(false) end;s.busy=true;local ran,ok,msg=pcall(lib.callback.await,'olu_wallet:boutique:buy',false,s.key,b.kind);if desk==s then close(s) end;cb(ran and ok==true);lib.notify({description=ran and msg or WalletL('transaction_not_confirmed_check_your_inventory'),type=ran and ok and 'success' or 'error'})end)
CreateThread(function()while true do Wait(300);local s=desk;if s and (not DoesEntityExist(s.actor) or IsEntityDead(s.ped) or s.ped~=PlayerPedId() or IsPauseMenuActive() or GetGameTimer()>s.ends or #(GetEntityCoords(s.ped)-point.coords)>3.4) then close(s) end end end)
AddEventHandler('QBCore:Client:OnPlayerUnload',function()close(desk)end);RegisterNetEvent('esx:onPlayerLogout',function()close(desk)end);AddEventHandler('onResourceStop',function(r)if r==GetCurrentResourceName() then sync(nil) end end)
