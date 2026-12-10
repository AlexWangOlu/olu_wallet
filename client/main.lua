local S,P,M=WalletSettings,WalletPose,WalletMechanisms
local active
local function trace(text) if GetConvarInt('olu_wallet_trace',0)==1 then print('[wallet-view] '..text) end end
local function note(text) trace(text);lib.notify({title=WalletL('wallet'),description=text,type='inform'}) end

-- Capture the seat once. Loading, inspection and stowing all belong to that seat;
-- never let a stale session follow a player into a different car or onto the street.
local function seating(p)
    if not IsPedInAnyVehicle(p,true) then return nil,nil end
    if IsPedSittingInAnyVehicle(p) then
        local v=GetVehiclePedIsIn(p,false)
        if v~=0 and DoesEntityExist(v) then
            for seat=-1,GetVehicleMaxNumberOfPassengers(v)-1 do
                if not IsVehicleSeatFree(v,seat,false) and GetPedInVehicleSeat(v,seat)==p then return v,seat end
            end
        end
    end
    return false,nil -- entering/exiting, not an established seat
end
local function eligible(p,v,seat)
    if not DoesEntityExist(p) or IsEntityDead(p) or IsPedRagdoll(p) or IsPedFalling(p)
        or IsPedSwimming(p) or IsPedCuffed(p) or IsPauseMenuActive() then return false end
    if v then
        return DoesEntityExist(v) and GetVehiclePedIsIn(p,false)==v and IsPedSittingInAnyVehicle(p)
            and GetPedInVehicleSeat(v,seat)==p and not IsPedDoingDriveby(p)
    end
    return not IsPedInAnyVehicle(p,true) and GetSelectedPedWeapon(p)==joaat('WEAPON_UNARMED')
end
-- Only the custom secondary task belongs exclusively to this resource. Never freeze
-- the locomotion task or clear a different resource's tasks to get out of a view.
local function playing(ped,dict,clip)
    local result=IsEntityPlayingAnim(ped,dict,clip,3)
    return result==true or result==1
end
local function releaseHands(ped,legacy)
    if not DoesEntityExist(ped) or not playing(ped,S.hands,'reach') then return end
    -- This unique pair identifies the previous build, even across a resource restart.
    -- A clipboard on its own belongs to other scripts and must not be touched.
    if legacy and not IsPedInAnyVehicle(ped,true) and playing(ped,S.pose,S.clip) then
        SetEntityAnimSpeed(ped,S.pose,S.clip,1.);StopAnimTask(ped,S.pose,S.clip,-8.)
        ClearPedTasks(ped)
    end
    SetEntityAnimSpeed(ped,S.hands,'reach',1.);StopAnimTask(ped,S.hands,'reach',-8.)
    ClearPedSecondaryTask(ped)
end
local function moving()
    return math.abs(GetDisabledControlNormal(0,30))>.15 or math.abs(GetDisabledControlNormal(0,31))>.15
end
local function clean(s)
    if active~=s then return end
    trace(('exit %s mode=%s cam=%s rendering=%s move=%s focus=%s bag=%s eligible=%s'):format(s.kind,s.mode or 'loading',s.cam or '-',GetRenderingCam(),moving(),IsNuiFocused(),tostring(LocalPlayer.state.invOpen),eligible(s.ped,s.vehicle,s.seat)))
    if s.publicView then TriggerServerEvent('olu_wallet:view:end',s.snapshot.id) end;active=nil;s.closed=true;pcall(WalletFinish.close)
    -- Give gameplay its camera back before touching the UI, DUI or entities.
    if s.cam then
        local rendering=GetRenderingCam()
        if s.rendering and (rendering==s.cam or not DoesCamExist(rendering)) then RenderScriptCams(false,false,0,true,false) end
        if DoesCamExist(s.cam) then DestroyCam(s.cam,false) end
        s.cam=nil
    end
    if s.pocketClip and DoesEntityExist(s.ped) and playing(s.ped,S.pocket.dict,s.pocketClip) then
        StopAnimTask(s.ped,S.pocket.dict,s.pocketClip,-5.)
    end
    if s.actor and DoesEntityExist(s.actor) then DeleteEntity(s.actor) end
    pcall(WalletHUD.hint,s,nil)
    if s.dialog then s.dialog=nil;pcall(lib.closeInputDialog) end
    local ok,why=pcall(WalletDocs.close);if not ok then print('[olu_wallet] face cleanup: '..tostring(why)) end
    local props=s.props or {}
    for _,e in ipairs(props) do
        if e and DoesEntityExist(e) then DetachEntity(e,true,false);DeleteEntity(e) end
    end
    if s.requested then
        for _,h in ipairs(s.models) do SetModelAsNoLongerNeeded(h) end
        RemoveAnimDict(s.primaryHands);RemoveAnimDict(S.pocket.dict)
        if s.fallbackRequested then RemoveAnimDict(S.hands) end
    end
end
local function streamError(s,reason,missing)
    print(('[olu_wallet] stream %s (%s): %s'):format(s.kind,reason,table.concat(missing,', ')))
    note(WalletL('wallet_stream_unavailable'))
    return false
end
local function modelName(s,hash)
    for _,name in pairs(s.design.models) do if joaat(name)==hash then return name end end
    if s.fitting and joaat(s.fitting)==hash then return s.fitting end
    if hash==s.cashHash then return hash==joaat('prop_anim_cash_note') and 'prop_anim_cash_note' or 'prop_cash_note_01' end
    return tostring(hash)
end
local function load(s)
    for _,h in ipairs(s.models) do
        if not IsModelInCdimage(h) or not IsModelValid(h) then return streamError(s,'invalid model',{modelName(s,h)}) end
    end
    s.requested=true;s.primaryHands=s.hands
    for _,h in ipairs(s.models) do RequestModel(h) end
    RequestAnimDict(s.primaryHands);RequestAnimDict(S.pocket.dict)
    local started=GetGameTimer()
    while active==s and s.ped==PlayerPedId() and eligible(s.ped,s.vehicle,s.seat) do
        local elapsed=GetGameTimer()-started
        local primary=HasAnimDictLoaded(s.primaryHands)
        -- All six reach clips use the same pose atlas. Never substitute a stock animation.
        if not primary and elapsed>=2000 and s.primaryHands~=S.hands and not s.fallbackRequested then
            s.fallbackRequested=true;RequestAnimDict(S.hands)
        end
        local hands=primary and s.primaryHands or (s.fallbackRequested and HasAnimDictLoaded(S.hands) and S.hands)
        local models=true
        for _,h in ipairs(s.models) do if not HasModelLoaded(h) then models=false;break end end
        local pocket=HasAnimDictLoaded(S.pocket.dict)
        if hands and pocket and models then s.hands=hands;return true end
        if elapsed>=6500 then
            local missing={}
            for _,h in ipairs(s.models) do if not HasModelLoaded(h) then missing[#missing+1]=modelName(s,h) end end
            if not hands then missing[#missing+1]=s.primaryHands;if s.fallbackRequested then missing[#missing+1]=S.hands end end
            if not pocket then missing[#missing+1]=S.pocket.dict end
            return streamError(s,'timeout',missing)
        end
        Wait(0)
    end
    return false
end
local function prop(hash,ped)
    local p=GetEntityCoords(ped);local e=CreateObjectNoOffset(hash,p.x,p.y,p.z-3.0,false,false,false);assert(e~=0,'failed to spawn wallet prop')
    SetEntityAsMissionEntity(e,true,true);SetEntityCollision(e,false,false);SetEntityHasGravity(e,false)
    -- SetEntityMatrix animates a drawable but does not perform a portal crossing.
    -- Move it above the floor after disabling physics, before posing it at the wrist.
    SetEntityCoordsNoOffset(e,p.x,p.y,p.z,false,false,false);return e
end
local function syncRoom(s,now)
    if s.nextRoom and now<s.nextRoom then return end
    s.nextRoom=now+250
    local interior=GetInteriorFromEntity(s.ped);local room=GetRoomKeyFromEntity(s.ped)
    if interior~=0 and room==0 then return end -- portal data not ready yet
    local function bind(e)
        if interior~=0 then
            if s.interior~=interior or s.room~=room or GetRoomKeyFromEntity(e)~=room or GetInteriorFromEntity(e)~=interior then
                ForceRoomForEntity(e,interior,room)
            end
        elseif s.interior and s.interior~=0 then ClearRoomForEntity(e) end
    end
    if interior~=0 or (s.interior and s.interior~=0) then
        bind(s.actor);for _,e in ipairs(s.props) do bind(e) end
    end
    s.interior,s.room=interior,room
end
local clamp,dot,project,bone,offset=WalletRig.clamp,WalletRig.dot,WalletRig.project,WalletRig.bone,WalletRig.offset
local socket,fold,placeLeaves,stage,pointer=WalletRig.socket,WalletRig.fold,WalletRig.placeLeaves,WalletRig.stage,WalletRig.pointer
-- Only one inventory job at a time. UI and network waits must never own the camera thread.
local function inventoryJob(s,op,kind)
    s.working=true;s.deadline=GetGameTimer()+12000
    CreateThread(function()
        local ok,why=xpcall(function()
            if active~=s or s.exit then return end
            if op then
                local done=WalletFlow.act(s,op,kind)
                if active~=s or s.exit then return end
                if done and (op=='give' or op=='drop') then s.cashAct=op;s.exit=true;return end
            end
            local fresh=WalletFlow.read(s)
            if active~=s or s.exit then return end
            if fresh then s.nextSnapshot=fresh else s.exit=true end
        end,debug.traceback)
        if not ok and active==s then print('[olu_wallet] '..why);s.exit=true end
        s.working=false
    end)
end
local function requestClose(s,kind)
    s.action=kind and 'inspect' or nil;s.actionKind=kind;s.exit=true
end
-- Manual exit gives the gameplay camera back on the input frame. The local scene
-- stays alive only to draw the same wallet in the actual player's hand until pocket contact.
local function pocket(s,mode)
    local ped=s.ped;local cfg=S.pocket;local start=GetGameTimer();local mech=s.design.mech
    RenderScriptCams(false,false,0,true,false);s.rendering=false
    SetEntityVisible(s.actor,false,false);WalletHUD.hint(s,nil)
    local loose=s.pick and (mode=='pull' or mode=='free' or mode=='return')
    if loose then socket(s,s.pick) end
    fold(s,'close');s.want=0;s.selected=nil;s.exit=true;s.mode='stowing'
    if s.publicView then TriggerServerEvent('olu_wallet:view:stow',s.snapshot.id) end
    local function play(clip,duration)
        s.pocketClip=clip;TaskPlayAnim(ped,cfg.dict,clip,8.,-5.,duration,48,0.,false,false,false)
    end
    play(cfg.hold,S.closeMs+220)
    local putAt
    while active==s and ped==PlayerPedId() and eligible(ped,s.vehicle,s.seat) and not LocalPlayer.state.invOpen and not IsNuiFocused() do
        local current=GetRenderingCam();if current~=s.cam and DoesCamExist(current) then return end
        local now=GetGameTimer();local age=now-start
        if age>=S.closeMs and not putAt then
            putAt=now;play(cfg.put,cfg.doneAt+180)
            if s.publicView then TriggerServerEvent('olu_wallet:view:pose',s.snapshot.id,false) end
        end
        local body=P.frame(ped);local wrist=bone(ped,S.right)
        local along=P.unit(GetPedBoneCoords(ped,S.right,.1,0.,0.)-wrist,body.y)
        local side=P.unit(GetPedBoneCoords(ped,S.right,0.,.1,0.)-wrist,body.x)
        local palm={p=wrist+along*.067,x=side,y=along,z=P.cross(side,along)}
        local elapsed=putAt and now-putAt or 0
        if elapsed>=cfg.slideAt then
            local pocketEdge=bone(ped,51826)+body.x*.054+body.y*.052+body.z*.018
            palm=P.blend(palm,{p=pocketEdge,x=body.y,y=body.z,z=body.x},P.ease((elapsed-cfg.slideAt)/(cfg.doneAt-cfg.slideAt)))
        end
        if mech then M.tick(s,clamp(GetFrameTime(),0,.1));M.place(s,palm) else placeLeaves(s,palm) end
        syncRoom(s,now);WalletCash.place(s);if WalletPress then WalletPress.draw(s) end
        if elapsed>=cfg.doneAt then return end
        DisablePlayerFiring(PlayerId(),true);Wait(0)
    end
end
local vehicleViewControls={68,69,70,80,81,82,85,91,92,99,100,114,331}
local function open(s)
    s.cashHash=joaat('prop_anim_cash_note');if not IsModelInCdimage(s.cashHash) then s.cashHash=joaat('prop_cash_note_01') end
    s.models[#s.models+1]=s.cashHash
    if not load(s) or not eligible(s.ped,s.vehicle,s.seat) then return end
    if not IsGameplayCamRendering() then note(WalletL('leave_the_current_camera_then_open_your_wallet'));return end
    -- Seek the frozen grip clip on a disposable, non-networked double, never on the player.
    -- Do not create a collidable clone or a stack of props inside the live player's capsule.
    local pos=GetEntityCoords(s.ped);local heading=GetEntityHeading(s.ped)
    local actor=CreatePed(4,GetEntityModel(s.ped),pos.x,pos.y,pos.z-3.0,heading,false,false)
    assert(actor and actor~=0 and actor~=s.ped,'could not create wallet actor')
    s.actor=actor
    SetEntityAsMissionEntity(actor,true,true);SetEntityCollision(actor,false,false)
    SetBlockingOfNonTemporaryEvents(actor,true);SetEntityInvincible(actor,true);FreezeEntityPosition(actor,true)
    SetEntityNoCollisionEntity(actor,s.ped,false);SetEntityNoCollisionEntity(s.ped,actor,false)
    ClonePedToTarget(s.ped,actor)
    SetEntityCoordsNoOffset(actor,pos.x,pos.y,pos.z,false,false,false);SetEntityHeading(actor,heading)
    for _,id in ipairs({S.left,S.right,S.index,S.thumb,S.head}) do assert(GetPedBoneIndex(actor,id)~=-1,'missing hand/head bone') end
    local function spawn(name) local e=prop(type(name)=='number' and name or joaat(name),s.ped);s.props[#s.props+1]=e;return e end
    local mech=s.design.mech;local m=s.design.models;if mech then M.spawn(s,spawn) else s.body=spawn(m.base);s.pages={base=s.body};s.rolls={};s.cards={}
    for _,h in ipairs(s.design.hinges) do
        s.pages[h.page]=spawn(m[h.page]);local rolls={};s.rolls[h.page]=rolls
        for j=1,7 do rolls[j]=spawn(m[h.page..'roll']) end
    end
    end
    for i,k in ipairs(s.design.slots) do s.cards[i]=spawn(k.model);socket(s,i) end;s.card=s.cards[1];WalletCash.setup(s,spawn);WalletFinish.open(s);if s.slot and s.snapshot.id and TriggerServerEvent then s.publicView=true;TriggerServerEvent('olu_wallet:view:start',s.slot,s.snapshot.id) end;WalletFlow.paint(s);WalletDocs.open(s)
    -- The baked reach clip drives both arms. A zero-speed full-body clipboard
    -- underneath it used to occupy the ped's primary task even after camera exit.
    -- Primary task on the local double only. An upper-body secondary task lets the
    -- idle torso move both shoulders underneath the authored, constant left grip.
    SetPedCanPlayAmbientBaseAnims(actor,false);SetPedCanArmIk(actor,false)
    SetPedCanHeadIk(actor,false);SetPedCanLegIk(actor,false);SetPedCanTorsoIk(actor,false)
    TaskPlayAnim(actor,s.hands,'reach',1000.,-8.,-1,9,0.,false,false,false)
    local deadline=GetGameTimer()+1500
    while not playing(actor,s.hands,'reach') do
        if active~=s or not eligible(s.ped,s.vehicle,s.seat) or GetGameTimer()>=deadline then return end
        SetEntityLocallyInvisible(actor);Wait(0)
    end
    s.hand=WalletRig.browseHand(s)
    s.lastFrame,s.row=WalletRig.reachFrame(s.hand,0)
    SetEntityAnimSpeed(actor,s.hands,'reach',0.);SetEntityAnimCurrentTime(actor,s.hands,'reach',s.lastFrame/4549)
    SetEntityLocallyInvisible(actor);Wait(0) -- let GTA evaluate the pose before reading the palm
    if active~=s or not DoesEntityExist(actor) or not eligible(s.ped,s.vehicle,s.seat) then return end
    if s.vehicle then
        -- The player keeps the actual seat task. Mount only the collisionless local
        -- double, lining its animated head up with the occupant instead of the chassis.
        local v=s.vehicle;local h=bone(s.ped,S.head);local a=bone(actor,S.head)
        local seatHead=GetOffsetFromEntityGivenWorldCoords(v,h.x,h.y,h.z)
        local head=GetOffsetFromEntityGivenWorldCoords(actor,a.x,a.y,a.z)
        local yaw=GetEntityHeading(s.ped)-GetEntityHeading(v)
        local c,sn=math.cos(math.rad(yaw)),math.sin(math.rad(yaw))
        FreezeEntityPosition(actor,false)
        AttachEntityToEntity(actor,v,0,seatHead.x-head.x*c+head.y*sn,seatHead.y-head.x*sn-head.y*c,
            seatHead.z-head.z,0.,0.,yaw,false,false,false,true,2,true)
        SetEntityLocallyInvisible(actor);Wait(0)
        if active~=s or not DoesEntityExist(actor) or not eligible(s.ped,v,s.seat) then return end
    end
    s.cam=CreateCam('DEFAULT_SCRIPTED_CAMERA',true);assert(DoesCamExist(s.cam),'wallet camera unavailable')
    fold(s,'open');stage(s);WalletCash.place(s);syncRoom(s,GetGameTimer());SetCamNearClip(s.cam,.015);SetCamFov(s.cam,43.);s.rendering=true;RenderScriptCams(true,true,S.enterCamMs,true,false)
    SetEntityLocallyInvisible(s.ped) -- frame-local; cancellation requires no visibility reset
    local tracing=GetConvarInt('olu_wallet_trace',0)==1
    local activatedAt=GetGameTimer();local mode='opening';Wait(0);local grip=0.;local originY=0.;local card=vector3(0,0,0);local returning,fromFree,returnStartedAt
    while active==s and DoesEntityExist(actor) and s.ped==PlayerPedId() and eligible(s.ped,s.vehicle,s.seat) and DoesEntityExist(s.body) and DoesEntityExist(s.card) do
        -- GET_RENDERING_CAM can be -1 before the render pass publishes a handle.
        -- A valid foreign handle means preemption; an unavailable one does not.
        syncRoom(s,GetGameTimer())
        local rendering=GetRenderingCam()
        if (rendering~=s.cam and DoesCamExist(rendering)) or
            (s.rendering and GetGameTimer()-activatedAt>1000 and (not IsCamActive(s.cam) or IsGameplayCamRendering())) then break end
        if not s.dialog and (LocalPlayer.state.invOpen or IsNuiFocused()) and not s.exit then requestClose(s) end
        if s.working and GetGameTimer()>s.deadline then
            if not s.exit then note(WalletL('wallet_timed_out_putting_wallet_away_check_your_inventory_an'));requestClose(s) end
        end
        if s.nextSnapshot then
            local fresh=s.nextSnapshot;s.nextSnapshot=nil
            local changed=not lib.table.matches(s.snapshot.docs,fresh.docs)
            s.snapshot=fresh;WalletFlow.paint(s);if changed then WalletDocs.open(s) end
        end
        if s.vehicle then
            -- Consume aim/fire, cinematic camera and wheel bindings, not steering or brakes.
            for _,key in ipairs(vehicleViewControls) do DisableControlAction(0,key,true) end
        end
        if not s.exit and not s.dialog then
            for _,key in ipairs({238,25,177}) do DisableControlAction(0,key,true) end
            if IsDisabledControlJustPressed(0,238) or IsDisabledControlJustPressed(0,25) or IsDisabledControlJustPressed(0,177) then
                requestClose(s);pocket(s,mode);return
            end
        end
        local dt=clamp(GetFrameTime(),0,.1);local alpha=1-math.exp(-dt*22);if mech then if not s.exit and s.inspect and not s.slot then s.want=(s.inspect-1)/33 end;M.tick(s,dt) end;local base=stage(s);local home=P.point(base,S.socket)
        if not s.showPlayer then SetEntityLocallyInvisible(s.ped) end
        local ped=actor
        local pinch=(bone(ped,S.thumb)+bone(ped,S.index))*.5
        DisablePlayerFiring(PlayerId(),true);for _,c in ipairs({1,2,21,22,23,24,25,30,31,32,33,34,35,37,38,44,45,75,140,141,142,177,237,238}) do DisableControlAction(0,c,true) end
        local held=(IsDisabledControlPressed(0,24) or IsDisabledControlPressed(0,237));local cursor,near=vector3(0,0,0),false
        local target
        local now=GetGameTimer();local elapsed=now-s.foldStartedAt
        if not mech and s.slot and s.inspect==1 and not s.exit then
            if IsDisabledControlJustPressed(0,24) then s.inspect=nil;fold(s,'open');elapsed=0 end
        end
        if not mech and mode=='opening' then
            if s.exit then fold(s,'close');mode='closing' elseif elapsed>=S.openMs and not s.inspect then mode='hover' end
        end
        s.mode=mode
        if not s.working and mode~='opening' and mode~='closing' then cursor,near=pointer(s,base,home) end
        local wheel=M and M.wheel() or 0
        if mech and mode=='opening' then
            if s.exit then s.inspect=nil;s.want=0;fold(s,'close');mode='closing'
            else
                if not s.mx then local h=s.handle;local ok,x,y=project(h);if ok then SetCursorLocation(x,y);s.mx,s.my=x,y end end
                SetMouseCursorThisFrame();s.mx,s.my=GetControlNormal(0,239),GetControlNormal(0,240)
                if not s.inspect or s.slot then M.openInput(s,wheel,held,IsDisabledControlJustPressed(0,24) or IsDisabledControlJustPressed(0,237)) end
                if s.t>=.998 and s.want==1 then mode='hover';s.inspect=nil end
            end
        elseif mode=='hover' and not s.exit and not s.working then
            if wheel~=0 then near=M.cycle(s,wheel,near)
            elseif s.selected then
                if WalletFlow.visible(s,s.design.slots[s.selected]) and (s.mx-s.wheelX)^2+(s.my-s.wheelY)^2<.013^2 then near=s.selected else s.selected=nil end
            end
        end
        local rawCursor=cursor
        if mode=='hover' and near and (mech or near==s.selected) then
            if mech then cursor=M.relative(base,M.tip(s,near))-S.socket else local k=s.design.slots[near];cursor=vector3((k.x0+k.x1)*.5,(k.y0+k.y1)*.5,k.dz) end
        elseif mode~='hover' and s.cursorBias then cursor=cursor+s.cursorBias end
        if mode=='hover' and not s.working and (IsDisabledControlJustPressed(0,24) or IsDisabledControlJustPressed(0,237)) and not s.exit then
            if near then
                s.edge=nil;s.grabMX,s.grabMY=s.mx,s.my;s.pick=near;s.cursorBias=cursor-rawCursor;s.card=s.cards[near];mode='reach';s.grabAt=now;originY=cursor.y;s.grabX=cursor.x
                local k=s.design.slots[s.pick];s.gripPoint=WalletRig.gripPoint(s,base,s.pick,cursor);s.travel=mech and M.extractVector(s,base,s.pick) or vector3(0,k.travel,.010)
            end
        end
        local zone
        if not s.exit and (mode=='reach' or mode=='pull' or mode=='free') then
            zone=WalletHUD.drag(s,s.design.slots[s.pick])
        else s.edge=nil end
        if mode=='reach' then
            target=s.gripPoint
            if not held or s.exit then
                -- A quick drag can cross a drop zone before the reach pose finishes.
                local k=s.design.slots[s.pick]
                if zone then s.action=zone;s.actionKind=WalletDocs.kind(k);s.exit=zone=='inspect' end
                mode='hover'
            elseif #(pinch-P.point(base,S.socket+target))<=S.contactRadius or (cursor.y-originY>.004 and #(s.hand-target)<.032) or now-s.grabAt>=180 then
                if mech then s.detached=s.pick else DetachEntity(s.card,true,false) end;card=vector3(0,0,0);s.pullAt=now;mode='pull'
            end
        end
        if mode=='pull' or mode=='free' then
            local k=s.design.slots[s.pick]
            if not held or s.exit then
                if zone and not s.exit then
                    s.action=zone;s.actionKind=WalletDocs.kind(k);if zone=='inspect' then s.exit=true end
                end
                returning=s.shownCard or card;fromFree=mode=='free';returnStartedAt=now;mode='return'
            elseif mode=='pull' then
                local dist=cursor.y-originY
                local k=s.design.slots[s.pick]
                if (WalletDocs.kind(k) or k.category=='cash') and s.my>s.grabMY then
                    dist=math.max(dist,(s.my-s.grabMY)*.55)
                end
                if mech then dist=math.max(dist,math.sqrt(((s.mx-s.grabMX)*GetAspectRatio(false))^2+(s.my-s.grabMY)^2)*.32) end
                -- Preserve early mouse travel, but never teleport from seated to fully loose in one tick.
                local t=math.min(clamp(dist/k.travel,0,1),P.ease((now-s.pullAt)/90))
                card=mech and s.travel*t or vector3(0,s.travel.y*t,s.travel.z*P.ease((t-.75)/.25));target=s.gripPoint+card
                if t>=.999 then mode='free';s.freeAt=now end
            else
                card=P.lerp(card,vector3(cursor.x-s.grabX,cursor.y-originY,.018),alpha);target=s.gripPoint+card
            end
        end
        if mode=='return' then
            local age=now-returnStartedAt;local edge=fromFree and s.travel or returning;local settle=fromFree and (s.exit and 55 or 170) or 0
            local slide=s.exit and 120 or 280
            if age<settle then card=P.lerp(returning,edge,P.ease(age/settle))
            else card=P.lerp(edge,vector3(0,0,0),P.ease((age-settle)/slide)) end
            target=s.gripPoint+card
            if age>=settle+slide then socket(s,s.pick);s.selected=nil;s.cursorBias=nil;s.shownCard=nil;mode='hover' end
        end
        if mode=='pull' or mode=='free' or mode=='return' then
            if mode=='free' then
                local rel=pinch-P.point(base,S.socket+s.gripPoint)
                local atFingers=vector3(dot(rel,base.x),dot(rel,base.y),dot(rel,base.z))
                -- Hand off from the exact exit point once; then follow the pinch without a trailing spring.
                local blendIn=(now-s.freeAt)/75
                s.shownCard=blendIn<1 and P.lerp(s.travel,atFingers,P.ease(blendIn)) or atFingers
            else s.shownCard=card end
            if mech then
                local q=s.baseSlots[s.pick];P.place(s.card,{x=q.x,y=q.y,z=q.z,p=q.p+base.x*s.shownCard.x+base.y*s.shownCard.y+base.z*s.shownCard.z})
            else P.place(s.card,{x=base.x,y=base.y,z=base.z,p=P.point(base,S.socket+offset(s,s.pick)+s.shownCard)}) end
        end
        if s.publicView then local opened=mech and s.t>.48 or (not mech and mode~='closing' and (s.inspect or 36)>18 and elapsed>550);if opened~=s.publicPose and now>=(s.nextPublic or 0) then s.publicPose=opened;s.nextPublic=now+240;TriggerServerEvent('olu_wallet:view:pose',s.snapshot.id,opened) end end
        WalletCash.place(s);if WalletPress and s.fadeAlpha~=0 then WalletPress.draw(s) end
        if mode=='hover' and not s.working and not s.exit and s.slot then
            if IsDisabledControlJustPressed(0,45) then s.action='pack' end
            if s.action or s.version~=WalletFlow.version or now>=s.refreshAt then
                local op=s.action;s.action=nil;inventoryJob(s,op,s.actionKind)
            end
        end
        if s.exit and mode=='hover' then if mech then s.want=0;s.selected=nil end;fold(s,'close');mode='closing' end
        -- One exit timeline: the engine pulls back while the card reseats and the leaves close.
        -- Do not wait for the last animation frame and then start a second camera transition.
        if s.exit and not s.returnAt then
            s.returnAt=now;RenderScriptCams(false,true,S.returnCamMs,true,false);s.rendering=false
        end
        if s.returnAt then
            local t=clamp((now-s.returnAt)/S.returnCamMs,0,1)
            local opacity=255-51*math.floor(5*P.ease((t-.60)/.35))
            if opacity~=s.fadeAlpha and opacity<255 then
                s.fadeAlpha=opacity;SetEntityAlpha(actor,opacity,false)
                for _,e in ipairs(s.props) do SetEntityAlpha(e,opacity,false) end
                s.showPlayer=opacity<=153
            end
            if t>=1 and mode=='closing' and now-s.foldStartedAt>=S.closeMs then s.foldComplete=true;break end
        end
        local engaged=mode=='reach' or mode=='pull' or mode=='free'
        local handle=mode=='opening' and mech and s.dragHandle and held
        local inContact=engaged or mode=='return' or handle
        local closure=mode=='reach' and .32 or inContact and .985 or .015
        grip=grip+(closure-grip)*alpha
        if handle then target=M.relative(base,s.handle)-S.socket
        elseif not inContact then target=WalletRig.browseHand(s) end
        -- Calibrate on a settled, relaxed pose once. Measure in palm space so a
        -- camera change cannot translate the hand. Never steer idle with the correction.
        if not s.trim and mode=='hover' and #(s.hand-target)<.002 then
            s.still=(s.still or 0)+dt
            if s.still>.30 then
                local rel=pinch-home
                s.trim=vector3(clamp(s.hand.x-dot(rel,base.x),-.015,.015),clamp(s.hand.y-dot(rel,base.y),-.015,.015),0)
            end
        elseif not s.trim then s.still=0 end
        s.prevTarget=target
        if inContact and s.trim then target=target+s.trim end
        -- Quick approach on press; a softer retreat after the card is seated.
        if #(target-s.hand)>.0014 then s.hand=P.lerp(s.hand,target,1-math.exp(-dt*(inContact and 32 or 15))) end
        local frame;frame,s.row=WalletRig.reachFrame(s.hand,grip,s.row)
        SetEntityAnimSpeed(ped,s.hands,'reach',0.)
        if not s.lastFrame or math.abs(s.lastFrame-frame)>.01 or math.abs(GetEntityAnimCurrentTime(ped,s.hands,'reach')*4549-frame)>.15 then SetEntityAnimCurrentTime(ped,s.hands,'reach',frame/4549);s.lastFrame=frame end
        local hint
        if (mode=='hover' or engaged) and not s.exit and not s.working then
            local shown=engaged and s.pick or near
            local label
            if shown then
                local k=s.design.slots[shown];local credential=WalletDocs.kind(k);label=WalletDocs.label(k) or (k.category=='cash' and WalletL('dollars_cash') or k.name)
                if credential and s.slot then
                    if mode=='hover' and not s.exit and not s.working and IsDisabledControlJustPressed(0,38) then requestClose(s,credential) end
                    label=label..WalletL('e_view')
                end
                if mech then local p=M.tip(s,shown);local a,b=p-base.x*.008,p+base.x*.008;DrawLine(a.x,a.y,a.z,b.x,b.y,b.z,237,215,170,245) else
                local a=P.point(base,S.socket+vector3(k.x0+.002,k.y1,k.dz+.002));local b=P.point(base,S.socket+vector3(k.x1-.002,k.y1,k.dz+.002))
                DrawLine(a.x,a.y,a.z,b.x,b.y,b.z,85,233,195,245) end
            end
            if engaged then hint=WalletHUD.dragHint(s) or WalletL('release_left_mouse_return_card')
            elseif s.slot then hint=(label and label..WalletL('left_drag') or '')..WalletL('r_insert_document_right_click_backspace_to_close')
            else hint=(label and label..' · ' or WalletL('wallet_preview'))..WalletL('left_drag_right_click_backspace_to_close') end
        end
        if mech and not s.exit and not s.working then
            if mode=='opening' then hint=mech.fit[8]..WalletL('drag_the_clasp_or_scroll_up_right_click_backspace_to_stow')
            end
        end
        if mode=='hover' and not s.exit and not s.working then hint=(hint or '')..WalletL('scroll_to_select') end
        WalletHUD.hint(s,not s.exit and not mech and s.slot and s.inspect==1 and WalletL('cover_left_click_to_open_right_click_backspace_to_stow') or hint)
        if tracing and mode=='hover' and (s.still or 0)>1 then
            local rel=pinch-home;local tip=vector3(dot(rel,base.x),dot(rel,base.y),dot(rel,base.z))
            if s.lastTip then s.maxStep=math.max(s.maxStep or 0,#(s.lastTip-tip)) end;s.lastTip=tip
            s.samples=(s.samples or 0)+1
            if s.samples==120 then print(('[wallet-steady] 120 frames max adjacent step %.2f mm'):format((s.maxStep or 0)*1000));s.samples=0;s.maxStep=0 end
        else s.lastTip=nil;s.maxStep=0;s.samples=0 end
        if tracing and (s.lastMode~=mode or not s.traceAt or now-s.traceAt>3500) then
            local f=GetEntityForwardVector(ped);local head=bone(ped,S.head);local palm=base.p-head
            local function dp(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end
            print(('[wallet-fit] %s palm(fwd,z)=%.3f,%.3f eye(fwd,z)=%.3f,%.3f bodyErr=%.3f contact=%.3f cursor=%.3f,%.3f near=%s anim=%s/%s'):format(mode,dp(palm,f),palm.z,dp(s.eye-head,f),s.eye.z-head.z,#(GetEntityCoords(s.body)-base.p),#(pinch-home),cursor.x,cursor.y,tostring(near),tostring(IsEntityPlayingAnim(ped,S.pose,S.clip,3)),tostring(IsEntityPlayingAnim(ped,s.hands,'reach',3))))
            print(('[wallet-check] pad=%.3f pinch-to-target=%.3f slot=%s'):format(s.pad,#(pinch-P.point(base,S.socket+(s.prevTarget or target))),tostring(s.pick or near)))
            print(('[wallet-clip] duration=%.1f row=%d frame=%.2f'):format(GetAnimDuration(s.hands,'reach'),s.row,frame));s.traceAt=now;s.lastMode=mode
        end
        Wait(0)
    end
end
local function studioBusy() return (WalletStudioPanel and WalletStudioPanel.busy()) or (WalletBoutique and WalletBoutique.busy and WalletBoutique.busy()) end
local function start(kind,inspect,slot,expected,fitSnapshot)
    if active or studioBusy() or WalletAtelier.editing() then return end;local ped=PlayerPedId();local vehicle,seat=seating(ped);if vehicle==false or not eligible(ped,vehicle,seat) then note(WalletL('wallet_pose_unavailable'));return end
    kind=(M and M.aliases[kind]) or kind or 'saddle';local design=WalletCollection[kind]
    if not design then note(WalletL('wallet_style_saddle_nocturne_fern_relay_letter_facet_lune_lo'));return end
    local s={slot=slot,ped=ped,vehicle=vehicle,seat=seat,hands=design.hands or S.hands,models={},props={},design=design,kind=kind,inspect=inspect};for _,name in pairs(design.models) do s.models[#s.models+1]=joaat(name) end;active=s
    if slot then SetTimeout(12000,function()
        if active==s and not s.snapshot then clean(s);note(WalletL('wallet_request_timed_out_try_again_shortly')) end
    end) end
    CreateThread(function() local ok,err=xpcall(function()
        s.snapshot=fitSnapshot or WalletFlow.read(s);if active~=s then return end
        if not s.snapshot or (expected and expected~=s.snapshot.id) then note(WalletL('wallet_unavailable'));return end
        open(s)
    end,debug.traceback);clean(s)
    if ok and s.foldComplete and s.cashAct and eligible(s.ped,s.vehicle,s.seat) then
        if s.cashAct=='drop' then WalletFlow.throwCash(s) else WalletFlow.cashGesture(s.cashAct,s.ped) end
    end
    if ok and s.slot and s.foldComplete and s.action=='inspect' and eligible(s.ped,s.vehicle,s.seat) then WalletFlow.act(s,'inspect',s.actionKind) end
    if not ok then print('[olu_wallet] '..err);note(WalletL('could_not_display_wallet_check_f8_for_diagnostics')) end end)
end
AddEventHandler('olu_wallet:atelier:cover',function(kind,slot,id)start(kind,1,slot,id)end)
AddEventHandler('olu_wallet:pocket:open',function(k,slot)if not WalletProviders.inventory then start(k,nil,slot)end end)
exports('useWallet',function(data) if not WalletProviders.inventory then return end; trace('inventory use '..tostring(data.name));if not active then WalletClientItems:useItem(data,function(ok) trace('inventory accepted='..tostring(not not ok));if ok then start((data.name or ''):match('^olu_(%w+)_wallet$'),nil,ok.slot or data.slot) end end) end end)
-- The preview spawns local props only. It never grants a wallet or inventory items.
RegisterCommand('walletreset',function()
    TriggerEvent('olu_wallet:studio:reset')
    if active then clean(active) end
    releaseHands(PlayerPedId(),true)
end,false)
-- BL uses this as a camera reservation, including during the studio's shutter handoff.
exports('isViewingWallet',function() return active~=nil or studioBusy()==true or WalletAtelier.editing() end)
local lastPos
RegisterCommand('walletstatus',function()
    local ped=PlayerPedId();local pos=GetEntityCoords(ped)
    print(('[wallet-status] scene=%s gameplay=%s hand=%s clipboard=%s frozen=%s control=%s focus=%s invOpen=%s invBusy=%s cuffed=%s moved=%.2fm'):format(
        active and active.kind or 'none',IsGameplayCamRendering(),IsEntityPlayingAnim(ped,S.hands,'reach',3),IsEntityPlayingAnim(ped,S.pose,S.clip,3),
        IsEntityPositionFrozen(ped),IsPlayerControlOn(PlayerId()),IsNuiFocused(),tostring(LocalPlayer.state.invOpen),tostring(LocalPlayer.state.invBusy),IsPedCuffed(ped),lastPos and #(pos-lastPos) or 0))
    lastPos=pos
end,false)
RegisterCommand('walletpreview',function(_,args)
    start(args and args[1],args and ({closed=1,mid=17})[args[2]])
end,false)
-- Fit a mechanism around the contents already replicated to the local owner. No token, no inventory actions.
RegisterCommand('walletfit',function(_,args)
    if GetConvarInt('olu_wallet_fit',0)~=1 or not (args and M.aliases[args[1]]) then return end
    local n=math.tointeger(tonumber(args[2]) or 0);if not n or n<1 then return end
    local it=WalletClientItems:GetPlayerItems()[n];if not it or not WalletAtelier.items[it.name] then return note(WalletL('select_a_wallet_slot_in_your_inventory')) end
    local docs={};for k,e in pairs((it.metadata or {}).oluDocuments or {}) do
        if (k=='state' or k=='social' or k=='driver') and type(e.record)=='table' then docs[k]=table.clone(e.record) end
    end
    start(args[1],nil,nil,nil,{docs=docs,cash=WalletClientItems:Search('count','money') or 0,loose={}})
end,false)
exports('useDocument',function(data) if not WalletProviders.inventory then return end;
    if active then return note(WalletL('close_your_wallet_before_using_a_loose_document')) end
    WalletClientItems:useItem(data) -- ox validates the use and emits its server-side usedItem event
end)
AddEventHandler('QBCore:Client:OnPlayerUnload',function() if active then clean(active) end end);RegisterNetEvent('esx:onPlayerLogout',function() if active then clean(active) end end)
AddEventHandler('onResourceStop',function(r) if r==GetCurrentResourceName() and active then clean(active) end end)


AddEventHandler('onClientResourceStart',function(name)
    if name==GetCurrentResourceName() and not active then releaseHands(PlayerPedId(),true) end
end)

-- Local driver for the opt-in soak test. It can only select an existing visible credential.
WalletCycleView=function(command,kind)
    local s=active
    if command=='state' then return s and s.mode or (s and 'loading' or 'idle') end
    if s and s.slot and s.mode=='hover' and not s.working and not s.exit and (not kind or s.snapshot.docs[kind]) then
        requestClose(s,kind);return true
    end
end
