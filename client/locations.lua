local points,blips={},{};local generation=0
local optionName='olu_wallet:talk'
local function leave(p)
    p.serial=(p.serial or 0)+1
    if p.actor then
        WalletStudioPanel.stationClosed(p.station)
        if not WalletProviders.target or GetResourceState('ox_target')=='started' then WalletTarget:removeLocalEntity(p.actor,optionName) end
        if DoesEntityExist(p.actor) then DeleteEntity(p.actor) end;p.actor=nil
    end
end
local function enter(p)
    local serial=p.serial
    CreateThread(function()
        local model=joaat(p.role=='press' and WalletCredentialDesk.vendor or WalletStudio.npc);local ok=pcall(lib.requestModel,model,5000)
        if not ok then return end
        if serial==p.serial then
            local ped=CreatePed(4,model,p.coords.x,p.coords.y,p.coords.z-1.,p.heading,false,false)
            if ped~=0 then p.actor=ped;SetEntityAsMissionEntity(ped,true,true);FreezeEntityPosition(ped,true);SetEntityInvincible(ped,true);SetBlockingOfNonTemporaryEvents(ped,true)
                WalletTarget:addLocalEntity(ped,{{name=optionName,icon='fa-solid fa-comments',label=p.role=='press' and p.title or WalletL('speak_to_the_registrar'),distance=2.3,
                    canInteract=function()return not WalletStudioPanel.busy() and not LocalPlayer.state.invOpen end,
                    onSelect=function() CreateThread(function() if p.role=='press' then WalletCredentialDesk.talk(p) else WalletStudioPanel.talk(p) end end) end}})
            end
        end;SetModelAsNoLongerNeeded(model)
    end)
end
local function sync(rows)
    generation=generation+1;local keep={}
    for _,s in ipairs(rows or {}) do
        blips[s.id]=WalletMap.apply(blips[s.id],s);local c=s.pos;local pos=vector3(c.x,c.y,c.z);local p=points[s.id]
        if p and p.coords==pos and p.heading==c.h then p.title=s.name;keep[s.id]=p
        else keep[s.id]=lib.points.new({coords=pos,distance=35,heading=c.h,serial=0,station=s.id,role=s.role,title=s.name,onEnter=enter,onExit=leave}) end
    end
    for id,p in pairs(points) do if keep[id]~=p then leave(p);p:remove() end end;for id,b in pairs(blips)do if not keep[id] then WalletMap.remove(b);blips[id]=nil end end;points=keep
end
RegisterNetEvent('olu_wallet:studio:locations',sync)
CreateThread(function() local g=generation;local rows=lib.callback.await('olu_wallet:studio:locations',false);if g==generation then sync(rows) end end)
AddEventHandler('onResourceStop',function(r) if r==GetCurrentResourceName() then sync({}) end end)
