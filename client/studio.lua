WalletStudioPanel={};local P=WalletStudioPanel;local camera=WalletStudioCamera
local session
local function notify(msg,ok) lib.notify({description=msg,type=ok and 'success' or 'error'}) end
function P.busy()return session~=nil end
local function clear(s)
    if not s or session~=s then return end
    session=nil;WalletHints.show('studio',nil);camera.release(s)
    if s.dict then RemoveAnimDict(s.dict);s.dict=nil end
    if s.token then TriggerServerEvent('olu_wallet:studio:leave',s.token) end
    if s.focus then SetNuiFocus(false,false) end;SendNUIMessage({studio='close'})
end
function P.stationClosed(id)if session and session.station==id then clear(session) end end
local function available()return not session and IsGameplayCamRendering() and not IsNuiFocused() and not LocalPlayer.state.invOpen and not exports.olu_wallet:isViewingWallet() and not IsEntityDead(PlayerPedId()) end
local function screen(s,mode,data)
    s.mode=mode;if not s.focus then SetNuiFocus(true,true);s.focus=true end
    local titles={dialogue='registrar',live='portrait',proof='proof'}
    WalletHints.show('studio',titles[mode],'chooseUI exitUI')
    SendNUIMessage({studio=mode,data=data,lang=WalletLanguage})
end
local function live(s)
    camera.live(s);screen(s,'live',{mood=s.mood,locked=s.locked,kind=s.kind,pan=s.pan,lift=s.lift,zoom=s.zoom})
end
local function recover(s,fn)
    local ok,err=xpcall(fn,debug.traceback);if not ok then clear(s);print('[walletstudio] '..err);notify(WalletL('session_interrupted_studio_closed')) end
end
RegisterCommand('walletadmin',function()
    if session and session.mode=='admin' then return clear(session) end
    if not available() then return end
    local s={ped=PlayerPedId(),mode='loading'};session=s
    recover(s,function()
        local r=lib.callback.await('olu_wallet:studio:admin',false,{op='read'})
        if session~=s then return end
        if not r or not r.ok or IsNuiFocused() then clear(s);return notify(r and r.error or WalletL('cannot_open_administration')) end
        screen(s,'admin',r)
    end)
end,false)
function P.talk(point)
    -- Let the target provider finish releasing its cursor before taking ownership.
    for _=1,8 do if not IsNuiFocused() then break end;Wait(25) end
    if not available() or not point.actor or not DoesEntityExist(point.actor) or #(GetEntityCoords(PlayerPedId())-point.coords)>2.8 then return end
    local s={station=point.station,title=point.title,actor=point.actor,ped=PlayerPedId(),locked=true,mood='normal',seq=0,pan=0,lift=0,zoom=100};session=s
    recover(s,function()camera.dialogue(s);screen(s,'dialogue',{title=s.title}) end)
end
RegisterNUICallback('studioClose',function(_,cb)clear(session);cb(true)end)
RegisterNUICallback('studioAdmin',function(body,cb)
    if not session or session.mode~='admin' then return cb({ok=false}) end
    local ok,r=pcall(lib.callback.await,'olu_wallet:studio:admin',false,body);cb(ok and r or {ok=false,error=WalletL('service_unavailable')})
end)
local function command(s,a)
    if a.op=='collect' and s.mode=='dialogue' and WalletStudio.kinds[a.kind] then
        local ok,msg=lib.callback.await('olu_wallet:studio:collect',false,s.station,a.kind)
        if session==s and ok then clear(s);notify(msg,true) end;return ok,msg
    elseif a.op=='compose' and s.mode=='dialogue' and (not a.kind or a.kind=='state' or a.kind=='driver') then
        local t=lib.callback.await('olu_wallet:studio:begin',false,s.station)
        if not t then return false,WalletL('move_closer_to_the_registrar_try_again_shortly') end
        if session~=s then TriggerServerEvent('olu_wallet:studio:leave',t);return false end
        s.token=t;s.kind=a.kind;s.ends=GetGameTimer()+175000
        local dict=IsPedMale(s.ped) and 'facials@gen_male@base' or 'facials@gen_female@base'
        lib.requestAnimDict(dict,2500);if session~=s then RemoveAnimDict(dict);return false end
        s.dict=dict;live(s);return true
    elseif a.op=='pose' and s.mode=='live' and WalletStudio.moods[a.mood] and type(a.locked)=='boolean' then
        s.mood=a.mood;s.locked=a.locked;camera.pose(s);return true
    elseif a.op=='frame' and s.mode=='live' then
        local function valid(n,min,max)return type(n)=='number' and n%1==0 and n>=min and n<=max end
        if not valid(a.pan,-80,80) or not valid(a.lift,-80,80) or not valid(a.zoom,75,150) then return false end
        s.pan,s.lift,s.zoom=a.pan,a.lift,a.zoom;s.width=nil;camera.frame(s);return true
    elseif a.op=='shutter' and s.mode=='live' then
        if s.retryAt and GetGameTimer()<s.retryAt then return false,WalletL('flash_recharging') end
        WalletHints.show('studio',nil);s.mode='exposing';s.seq=s.seq+1;s.retryAt=GetGameTimer()+5200;s.shotEnds=GetGameTimer()+38000
        s.width=nil;camera.frame(s);SendNUIMessage({studio='exposing'})
        Wait(80);if session==s then TriggerServerEvent('olu_wallet:studio:shutter',s.token,s.seq,s.mood,WalletPortrait.provider()) end;return true
    elseif a.op=='retake' and s.mode=='proof' then live(s);return true
    elseif a.op=='save' and s.mode=='proof' and WalletStudio.filters[a.filter] then
        local ok=lib.callback.await('olu_wallet:studio:photo',false,s.token,s.seq,a.filter)
        if not ok then return false,WalletL('could_not_archive_retake_the_photograph') end
        if session~=s then return true end
        s.token=nil
        if s.kind then
            local issued,msg=lib.callback.await('olu_wallet:studio:collect',false,s.station,s.kind)
            clear(s);notify(issued and msg or (WalletL('photo_archived')..(msg or WalletL('collect_your_document_again'))),issued);return true
        end
        clear(s);notify(WalletL('portrait_archived'),true);return true
    end
    return false,WalletL('this_step_has_changed')
end
RegisterNUICallback('studioDesk',function(a,cb)
    local s=session;if not s or s.busy or type(a)~='table' then return cb({ok=false,error=WalletL('please_wait')}) end
    s.busy=true;local done,ok,msg=xpcall(command,debug.traceback,s,a);s.busy=false
    if not done then clear(s);print('[walletstudio] '..tostring(ok));return cb({ok=false,error=WalletL('studio_closed')}) end
    cb({ok=ok==true,error=not ok and msg or nil})
end)
lib.callback.register('olu_wallet:studio:headPart',function(token,seq,index)
    local s=session;if not s or s.mode~='exposing' or s.token~=token or s.seq~=seq then return end
    if index==1 then s.upload=WalletPortrait.read(s.model or s.ped);s.part=1 end
    if session~=s or s.seq~=seq or s.part~=index or not s.upload then return end
    local offset=(index-1)*4096;local part=s.upload:sub(offset+1,offset+4096);local final=offset+#part>=#s.upload
    s.part=index+1;if final then s.upload=nil end;return part,final
end)
RegisterNetEvent('olu_wallet:studio:proof',function(token,seq,length,why)
    local s=session;if not s or s.mode~='exposing' or s.token~=token or seq~=s.seq then return end
    recover(s,function()
        if not length then s.mode='live';s.width=nil;screen(s,'live',{mood=s.mood,locked=s.locked,kind=s.kind,pan=s.pan,lift=s.lift,zoom=s.zoom});notify(why or WalletL('no_print_received_retake_photo'));return end
        if type(length)~='number' or length%1~=0 or length<1 or length>70000 then clear(s);return end
        camera.release(s);s.mode='developing';SendNUIMessage({studio='developing'})
        for offset=1,length,4096 do
            local part=lib.callback.await('olu_wallet:studio:proofPart',false,token,seq,offset)
            if session~=s then return end
            if type(part)~='string' or #part~=math.min(4096,length-offset+1) then clear(s);notify(WalletL('print_transfer_interrupted_retake_the_photograph'));return end
            s.parts=s.parts or {};s.parts[#s.parts+1]=part
        end
        local image=table.concat(s.parts);s.parts=nil;screen(s,'proof',{image=image,kind=s.kind,mood=s.mood})
    end)
end)
CreateThread(function()while true do
    local s=session;if s then
        local dead=s.ped~=PlayerPedId() or IsEntityDead(s.ped) or IsPauseMenuActive() or LocalPlayer.state.invOpen
        local gone=s.actor and (not DoesEntityExist(s.actor) or #(GetEntityCoords(s.ped)-GetEntityCoords(s.actor))>3.5)
        local lost=s.cam and GetGameTimer()>s.camGrace and (not DoesCamExist(s.cam) or GetRenderingCam()~=s.cam or (s.model and not DoesEntityExist(s.model)))
        if dead or gone or lost or (s.ends and GetGameTimer()>s.ends) or ((s.mode=='exposing' or s.mode=='developing') and GetGameTimer()>s.shotEnds) then clear(s)
        elseif s.mode=='dialogue' then SetEntityLocallyInvisible(s.ped) -- never occlude the clerk; one frame only
        elseif s.mode=='live' or s.mode=='exposing' then
            local ok,err=pcall(camera.frame,s);if not ok then clear(s);print('[walletstudio] '..tostring(err));notify(WalletL('session_ended_speak_to_the_registrar_again')) end
        end
    end
    Wait(s and (s.mode=='live' or s.mode=='exposing' or s.mode=='dialogue') and 0 or 150)
end end)
AddEventHandler('QBCore:Client:OnPlayerUnload',function()clear(session)end);RegisterNetEvent('esx:onPlayerLogout',function()clear(session)end)
AddEventHandler('onResourceStop',function(r)if r==GetCurrentResourceName() or r=='ox_target' then clear(session) end end)
AddEventHandler('olu_wallet:studio:reset',function()clear(session)end)
