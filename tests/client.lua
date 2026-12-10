-- Independent, deterministic harness: real resource state machine with mocked GTA natives.
local dir=RESOURCE_DIR or '.';local now=0;local key;local co;local attached={};local alive={};local stamp={};local clips={};local ik=0;local creates=0;local cam=1;local dead=false;local miss=false;local threads=0;local hooks,commands,api={},{},{}
local mt={};function vector3(x,y,z)return setmetatable({x=x,y=y,z=z},mt) end
function mt.__add(a,b)return vector3(a.x+b.x,a.y+b.y,a.z+b.z)end
function mt.__sub(a,b)return vector3(a.x-b.x,a.y-b.y,a.z-b.z)end
function mt.__mul(a,b)return vector3(a.x*b,a.y*b,a.z*b)end
function mt.__div(a,b)return a*(1/b) end
function mt.__len(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z) end
local zero=vector3(0,0,0);local X=vector3(1,0,0);local Y=vector3(0,1,0);local Z=vector3(0,0,1)
function GetEntityMatrix()return Y,X,Z,zero end
function GetEntityCoords()return zero end
function GetEntityForwardVector()return Y end
function GetPedBoneCoords(p,id)if id==0x796e then return vector3(0,0,.2) end;return miss and X or WalletSettings.socket end
function GetGameTimer()return now end
function TriggerEvent()end
function SetTimeout()end
function GetPedBoneIndex(_,id)return id+1 end
function GetEntityModel()return 3 end
function PlayerPedId()return 1 end
local actorId=90000
local room,interior=0,0;local rooms={}
function GetInteriorFromEntity(e)return e==1 and interior or (rooms[e] and rooms[e][1] or 0)end
function GetRoomKeyFromEntity(e)return e==1 and room or (rooms[e] and rooms[e][2] or 0)end
function ForceRoomForEntity(e,i,r)assert(e~=1 and alive[e]);rooms[e]={i,r}end
function ClearRoomForEntity(e)assert(e~=1 and alive[e]);rooms[e]=nil end

function CreatePed(_,model,x,y,z,h,network) assert(model==3 and z< -1 and not network and not alive[actorId]);alive[actorId]=true;return actorId end
function ClonePedToTarget(p,a)assert(p==1 and a==actorId)end
function SetEntityNoCollisionEntity(a,b)assert((a==1 and b==actorId) or (a==actorId and b==1))end
function SetEntityLocallyInvisible(p) assert(p==1 or p==actorId) end
function FreezeEntityPosition(p,on) assert(p==actorId and on) end
function SetBlockingOfNonTemporaryEvents()end;function SetEntityInvincible()end
function SetEntityCoordsNoOffset()end;function SetEntityHeading()end;function GetEntityHeading()return 0 end
function PlayerId()return 0 end
function joaat(s)if s:match('^%+') or s=='olu_reader_stow' then local hash=0;for i=1,#s do hash=hash*31+s:byte(i) end;return hash end;return s end
function GetSelectedPedWeapon()return 'WEAPON_UNARMED' end
function DoesEntityExist(e)return e==1 or alive[e] end
function IsEntityDead()return dead end
function IsControlJustPressed(_,k)return k==key end
function GetFollowPedCamViewMode()return cam end
function SetFollowPedCamViewMode(n)cam=n end
function GetResourceKvpString()return nil end
function GetCurrentResourceName()return 'olu_wallet' end
local named,modelOf={},{};function CreateObjectNoOffset(hash)creates=creates+1;local e=10+creates;alive[e]=true;named[hash]=e;modelOf[e]=hash;return e end
function AttachEntityToEntity(a,b,...)attached[a]=b end
function DetachEntity(a)attached[a]=nil end
function DeleteEntity(e)alive[e]=nil;attached[e]=nil end
function IsEntityAttached(e)return attached[e]~=nil end
function PlayEntityAnim(_,n)clips[#clips+1]=n;return true end
function SetEntityMatrix(e,...)assert(not attached[e]);for _,v in ipairs({...})do assert(v==v)end;stamp[e]=true end
function SetIkTarget(...)ik=ik+1 end
function Wait()coroutine.yield() end
function CreateThread(f)co=coroutine.create(f);threads=threads+1 end
function GetOffsetFromEntityGivenWorldCoords(_,x,y,z)return vector3(x,y,z) end
for _,n in ipairs({'SetPedCanArmIk','SetPedCanHeadIk','SetPedCanLegIk','SetPedCanTorsoIk','SetPedCanPlayAmbientBaseAnims'}) do _G[n]=function(p,on)assert(p==actorId and not on)end end
function GetConvarInt(name)return 0 end
function RegisterCommand(n,f)commands[n]=f end
function AddEventHandler(n,f)hooks[n]=f end
RegisterNetEvent=AddEventHandler
WalletProviders={inventory=true}
exports=setmetatable({ox_inventory={useItem=function(_,data,f)f(data)end}},{__call=function(_,n,f)api[n]=f end})
for _,n in ipairs({'IsPedInAnyVehicle','IsPedFalling','IsPedSwimming','IsPedCuffed','IsPedRagdoll','IsPauseMenuActive'})do _G[n]=function()return false end end
for _,n in ipairs({'IsModelInCdimage','IsModelValid','HasModelLoaded','HasAnimDictLoaded','IsEntityPlayingAnim'})do _G[n]=function()return true end end
for _,n in ipairs({'SetEntityCollision','SetEntityHasGravity','SetEntityAsMissionEntity','RequestModel','RequestAnimDict','RemoveAnimDict','SetModelAsNoLongerNeeded','DisablePlayerFiring','DisableControlAction','StopAnimTask','TaskPlayAnim','BeginTextCommandThefeedPost','EndTextCommandThefeedPostTicker','AddTextComponentSubstringPlayerName','BeginTextCommandDisplayHelp','EndTextCommandDisplayHelp'})do _G[n]=function()end end
WalletClientItems=exports.ox_inventory
WalletFlow={version=0,read=function(s)s.refreshAt=9999999;s.version=0;return {docs={},loose={{slot=3,kind='state'}},cash=50} end,paint=function()end,visible=function()return true end}
WalletDocs={open=function()end,close=function()end,kind=function()end,label=function()end}
function GetModelDimensions()return vector3(-.04,-.03,0),vector3(.04,.03,.001) end
function SetEntityAlpha(e,a)assert(e~=1 and alive[e] and a>=0 and a<=255) end
function SetEntityVisible()end
local prompt
function IsUsingKeyboard() return true end
function RegisterKeyMapping() end
function GetControlInstructionalButton()return 't_Key' end
function SendNUIMessage(m)
    if m.walletControls~=nil then prompt=m.walletControls and m.walletControls.title or nil end
end
lib={notify=function()end,isTextUIOpen=function()return prompt~=nil,prompt end,showTextUI=function(t)prompt=t end,hideTextUI=function()prompt=nil end}
json=json or require('cjson')
function GetCurrentResourceName()return 'olu_wallet' end
function LoadResourceFile(_,name)local f=assert(io.open(dir..'/'..name,'rb'));local s=f:read('*a');f:close();return s end
function GetConvar(_,fallback)return fallback end
assert(loadfile(dir..'/shared/locale.lua'))();assert(loadfile(dir..'/shared/catalog.lua'))();WalletAtelier.editing=function()return false end;WalletFinish={close=function()end,open=function()end}

for _,n in ipairs({'config/client','client/hints','client/collection','client/fit','client/pose','client/mechanisms','client/cash','client/edge_hud','client/rig','client/main'})do assert(loadfile(dir..'/'..n..'.lua'))()end
local matrices={};local held=false;local dx,dy=0,0;local sx,sy=.5,.5;local pos,focus;local camLive;local handPose;local blend=0
function SetMouseCursorThisFrame()end
function SetCursorLocation(x,y)sx,sy=x,y end
function GetControlNormal(_,axis)if axis==239 then sx=sx+dx*.19;return sx else sy=sy+dy*.19;return sy end end
for _,n in ipairs({'SetTextFont','SetTextScale','SetTextCentre','SetTextOutline','BeginTextCommandDisplayText','EndTextCommandDisplayText'}) do _G[n]=function()end end
function GetFrameTime()return .016 end
function DoesCamExist(c)return c==88 end
function IsGameplayCamRendering()return not camLive end;function IsCamActive() return camLive end
function CreateCam()return 88 end
local blends,stows,pocketClip=0,0,nil;function RenderScriptCams(on,ease,ms)if not on and ease then assert(ms>=300);blends=blends+1 end;camLive=on end
function GetRenderingCam()return camLive and 88 or -1 end
function DestroyCam(c)assert(c==88) end
function SetCamCoord(_,x,y,z)pos=vector3(x,y,z) end
function PointCamAtCoord(_,x,y,z)focus=vector3(x,y,z) end
function SetCamFov() end
function SetCamNearClip() end
function DrawRect() end;function DrawLine() end
function GetAspectRatio()return 16/9 end
function SetEntityAnimCurrentTime(p,dict,clip,v)assert(p==actorId,'sought live player animation');if clip=='base' then return end;assert((dict=='olu_wallet_grip_v3' or dict:match('^ow6_grip_')) and clip=='reach');blend=v end
function GetEntityAnimCurrentTime()return blend end
function SetEntityAnimSpeed()end
function TaskPlayAnim(p,dict,clip,_,_,_,flags)if p==1 then assert(dict==WalletSettings.pocket.dict and flags==48);pocketClip=clip;if clip==WalletSettings.pocket.hold then stows=stows+1 end;return end;assert(p==actorId);if dict=='olu_wallet_grip_v3' then handPose=clip=='reach' and flags==9 end end
function IsDisabledControlJustPressed(_,k)return k==key end
function IsDisabledControlPressed(_,k)return k==24 and held end
local moveAxis=0
function GetDisabledControlNormal(_,c) if c==30 or c==31 then return moveAxis end;return c==1 and dx or dy end
LocalPlayer={state={}};function IsNuiFocused()return false end;function ClearPedSecondaryTask()end;function ClearPedTasks()end
local B
function SetEntityMatrix(e,y1,y2,y3,x1,x2,x3,z1,z2,z3,p1,p2,p3)
    assert(not attached[e]);local f={x=vector3(x1,x2,x3),y=vector3(y1,y2,y3),z=vector3(z1,z2,z3),p=vector3(p1,p2,p3)}
    if modelOf[e]:match('_base$') then B=f end;matrices[e]=f;stamp[e]=true
end
local function home()return WalletPose.point(B,WalletSettings.socket) end
local function dot(a,b)return a.x*b.x+a.y*b.y+a.z*b.z end
function GetScreenCoordFromWorldCoord(x,y,z)local d=vector3(x,y,z)-home();return true,.5+dot(d,B.x)*2,.5-dot(d,B.y)*2 end
function GetWorldCoordFromScreenCoord(x,y)return home()+B.z*.3+B.x*((x-.5)/2)+B.y*((.5-y)/2),B.z*(-1) end
function GetPedBoneCoords(p,id,u,v)
    if p==1 then return X*(.1+(u or 0))+Y*(v or 0) end
    if id==0x796e then return Z*.3 end
    if id==WalletSettings.left then local y=Y*.8+Z*.6;return (X*.73+y*.68)*(u or 0)+(y*.73-X*.68)*(v or 0) end
    if id==0x0ffa or id==0x104a or id==0x105a or id==0x102a or id==0x103a then return zero end;return miss and X or (home()+((held and not attached[named.ow4_saddle_card0] and matrices[named.ow4_saddle_card0]) and B.x*.051+B.y*.085+B.z*.012 or zero))
end
local inputMap={[24]='primary',[25]='secondary',[177]='back',[38]='use',[45]='pack',[15]='up',[14]='down'}
local previousHold=false
local function step(k,mx,my)
    if inputMap[k] then commands['+olu_wallet_'..inputMap[k]]() end
    if previousHold and not held then commands['-olu_wallet_primary']() end
    previousHold=held
    key=k;dx=mx or 0;dy=my or 0;now=now+16;if coroutine.status(co)~='dead' then assert(coroutine.resume(co)) end;key=nil end
local function run(n)for i=1,n do step()end end
local function runOpen(n,kind)
    for i=1,n do
        step()
        for _,h in ipairs(WalletCollection[kind].hinges) do
            local leaf=matrices[named[WalletCollection[kind].models[h.page]]]
            assert(#(leaf.x-B.x)<1e-5 and #(leaf.z-B.z)<1e-5,kind..' cover moved during card return')
        end
    end
end
local writes,oldPlace=0,WalletPose.place
WalletPose.place=function(...)writes=writes+1;return oldPlace(...)end
local function cleared()assert(not prompt,'wallet hint survived close');assert(not next(alive) and not camLive and coroutine.status(co)=='dead') end
api.useWallet({slot=12});step();commands.walletpreview();assert(threads==1);run(100)
assert(camLive and handPose and attached[named.ow4_saddle_card0]==11 and #(focus-home())<.04 and #(pos-focus)>.28)
-- Clicking away must not pull even when our mock fingers are at the slot.
sy=.5-(WalletCollection.saddle.slots[1].y0+WalletCollection.saddle.slots[1].y1);step(nil,-1,0);held=true;step(24);run(3);assert(attached[named.ow4_saddle_card0]==11);held=false;step(nil,1,0)
-- Pointer on the socket without real contact must not detach.
miss=true;held=true;step(24);run(5);assert(attached[named.ow4_saddle_card0]==11);miss=false;run(10)
assert(not attached[named.ow4_saddle_card0] and blend>.66);run(60);assert(#(matrices[named.ow4_saddle_card0].p-home()-B.x*WalletCollection.saddle.slots[1].dx-B.y*WalletCollection.saddle.slots[1].dy-B.z*WalletCollection.saddle.slots[1].dz)<1e-6)
-- Half pull is proportional, then releasing reseats the original entity.
step(nil,0,-.30);assert(math.abs(dot(matrices[named.ow4_saddle_card0].p-home(),B.y)-WalletCollection.saddle.slots[1].dy-.0285)<.0001)
held=false;runOpen(30,'saddle');assert(attached[named.ow4_saddle_card0]==11);step(nil,0,.30)
held=true;step(24);step(nil,0,-.75);run(6);step(nil,.5,0);run(16)
assert(dot(matrices[named.ow4_saddle_card0].p-home(),B.x)>.04 and dot(matrices[named.ow4_saddle_card0].p-home(),B.y)>.06)
held=false;runOpen(32,'saddle')
-- Click right/rear social card at a different x than its nominal corner. Cross other
-- named rows while held: the original entity stays selected and reseats on release.
step(nil,(.118-.0475)/.095,(.07125+.007-.012)/.095);held=true;step(24);run(14)
assert(not attached[named.ow4_saddle_card1] and attached[named.ow4_saddle_card0]==11 and attached[named.ow4_saddle_card6]==named[WalletCollection.saddle.models.right])
step(nil,-.8,-.9);run(10);assert(not attached[named.ow4_saddle_card1]);held=false;run(40);assert(attached[named.ow4_saddle_card1]==named[WalletCollection.saddle.models.right])
step(25);run(155);cleared();assert(creates==10+#WalletCollection.saddle.slots)
held=false;commands.walletpreview();run(4);dead=true;step();cleared();dead=false
commands.walletpreview();run(4);hooks.onResourceStop('olu_wallet');step();cleared()
for _,kind in ipairs({'saddle','nocturne','fern'}) do
    commands.walletpreview(0,{kind});run(2);local r=named[WalletCollection[kind].models.right];local closed=matrices[r];assert(dot(closed.x,B.x)<-.96)
    run(41);local half=matrices[r];assert(#(half.p-closed.p)>.02);run(60);assert(dot(matrices[r].x,B.x)>.999)
    for _,slot in ipairs(WalletCollection[kind].slots) do assert(attached[named[slot.model]]==named[WalletCollection[kind].models[slot.page]]) end
    local design=WalletCollection[kind];local counts={cash=0,id=0,card=0}
    for _,slot in ipairs(design.slots) do
        counts[slot.category]=counts[slot.category]+1
        local entity=named[slot.model];sx=.5+slot.x0+slot.x1-2*design.baseX;sy=.5-slot.y0-slot.y1
        held=true;step(24);run(15);assert(not attached[entity],kind..': cannot pick '..slot.name)
        for _,other in ipairs(design.slots) do if other~=slot then assert(attached[named[other.model]]) end end
        sy=sy-2*(slot.travel+.005);run(6);held=false;runOpen(60,kind)
        assert(attached[entity]==named[WalletCollection[kind].models[slot.page]])
    end
    assert(counts.cash==1 and counts.id==1 and counts.card==2)
    local before=stows;step(25);assert(not camLive and stows==before+1 and pocketClip==WalletSettings.pocket.hold);run(10)
    assert(alive[r] and dot(matrices[r].x,B.x)>-.96,kind..': still closing in gameplay view');run(21)
    assert(alive[r] and pocketClip==WalletSettings.pocket.put and dot(matrices[r].x,B.x)<-.96);run(42);cleared()
end
for alias,kind in pairs(WalletMechanisms.aliases) do
    commands.walletpreview(0,{alias});run(5);assert(camLive and WalletCycleView('state')=='opening',kind)
    for _=1,4 do step(15);run(4) end;run(30);assert(WalletCycleView('state')=='hover',kind)
    -- Navigate only populated slots. A drag may not consume extra wheel detents or fold the housing.
    local old=WalletFlow.visible;WalletFlow.visible=function(_,k)return k.category=='cash' or k.category=='id' end
    step(15);local first=prompt;step(15);assert(prompt~=first and prompt:find('Browsing'),kind);step(14);assert(prompt==first)
    held=true;step(24);run(16);step(15);held=false;run(40);assert(WalletCycleView('state')=='hover',kind)
    WalletFlow.visible=old;step(25);run(145);cleared()
end
-- Two different documents separated by an empty sleeve. No cash, no operation ticket.
local visibleBefore=WalletFlow.visible
for _,design in pairs(WalletCollection) do if design.mech then
    local s={design=design,mx=.3,my=.5};WalletFlow.visible=function(_,k)return k==design.slots[1] or k==design.slots[3] end
    assert(WalletMechanisms.cycle(s,1,nil)==1 and WalletMechanisms.cycle(s,1,nil)==3)
    assert(WalletMechanisms.cycle(s,1,nil)==1 and WalletMechanisms.cycle(s,-1,nil)==3)
    WalletFlow.visible=function()return false end;assert(not WalletMechanisms.cycle(s,1,nil) and not s.selected)
end end
WalletFlow.visible=visibleBefore
print('PASS: 5 streamed mechanisms, scroll open/previous/next, skip empty, drag/reseat, close')
print('PASS: close-up framing, custom pinch, click miss, fingertip contact, stationary hold, drag, return, exit, death, stop, and original bifold/trifold cycles')

-- A never-resolving inventory callback must not stop the render loop or its exit path.
local job
function CreateThread(f) if co and coroutine.status(co)=='running' then job=coroutine.create(f) else co=coroutine.create(f) end end
local function blocked()
    api.useWallet({slot=12});step();run(100);assert(camLive);WalletFlow.act=function() Wait() end
    job=nil;step(45);assert(job);assert(coroutine.resume(job));assert(coroutine.status(job)=='suspended')
end
blocked();now=now+13000;step();run(140);cleared();assert(coroutine.resume(job) and coroutine.status(job)=='dead')
blocked();local old=WalletDocs.close;WalletDocs.close=function() error('simulated DUI shutdown error') end
commands.walletreset();assert(not camLive and not next(alive));WalletDocs.close=old;step();cleared()
commands.walletpreview();run(2);assert(camLive);assert(coroutine.resume(job));assert(camLive);commands.walletreset();step();cleared()
print('PASS: stalled inventory RPC times out, manual camera rescue survives DUI failure, stale job cannot touch new view')

commands.walletpreview();run(100);assert(camLive);moveAxis=1;run(18);assert(camLive and alive[actorId]);moveAxis=0;step(177);run(140);cleared()
commands.walletpreview();run(100);LocalPlayer.state.invOpen=true;step();run(140);cleared();LocalPlayer.state.invOpen=false
print('PASS: walking does not close; Backspace and inventory handoffs fold and ease back')

for i=1,1000 do
    local kind=({'saddle','nocturne','fern','relay','letter','facet','lune','loom'})[i%8+1]
    commands.walletpreview(0,{kind});run(2);assert(camLive and alive[actorId]);now=now+2000;step();step(25);now=now+2000;step();now=now+WalletSettings.pocket.doneAt+16;step();cleared()
end
assert(stows>=1000);print('PASS: 1000 repeated eight-model open/close cycles; zero owned entities/cameras at every exit')

-- Native can report -1 on initial frames even with a perfectly healthy script cam.
local currentRendering=GetRenderingCam
function GetRenderingCam() return -1 end
commands.walletpreview();step();run(6);assert(camLive and alive[actorId]);GetRenderingCam=currentRendering
now=now+2000;step();step(25);now=now+2000;step();now=now+WalletSettings.pocket.doneAt+16;step();cleared()
print('PASS: transient missing render handle at camera startup does not prematurely close the wallet')

interior,room=12,34;commands.walletpreview(0,{'loom'});run(2);assert(camLive)
for e in pairs(alive) do assert(GetRoomKeyFromEntity(e)==34) end
room=42;run(17);for e in pairs(alive) do assert(GetRoomKeyFromEntity(e)==42) end
interior,room=0,0;run(17);for e in pairs(alive) do assert(GetInteriorFromEntity(e)==0) end
commands.walletreset();step();cleared();print('PASS: every prop and hand double follows the indoor room and clears outside')

for _,kind in ipairs({'fern','loom'}) do
    commands.walletpreview(0,{kind});run(125);writes=0;run(120)
    assert(writes==0,kind..' submitted a stationary pose');print(('stable %s / 120 frames: %d pose writes'):format(kind,writes));commands.walletreset();step();cleared()
end

-- Check the actual indexed hand target, not just the cursor. A wheel detent or
-- pointing at print must leave the hand in the margin; pressing the same card must not.
do
    local browse=WalletRig.browseHand;local s
    WalletRig.browseHand=function(scene)s=scene;return browse(scene) end
    for _,kind in ipairs({'saddle','nocturne','fern','relay','facet','letter','lune','loom'}) do
        commands.walletpreview(0,{kind});run(120)
        if s.design.mech then for i=1,4 do step(15);run(5) end end
        run(90);assert(s.mode=='hover',kind)
        for i,k in ipairs(s.design.slots) do
            step(15);run(6)
            assert(#(s.hand-browse(s))<.002,kind..': wheel moved hand over card')
            local clearance
            if s.design.mech then
                local b=s.placedBase;local lip=WalletMechanisms.relative(b,WalletMechanisms.tip(s,i))-WalletSettings.socket
                clearance=math.sqrt((lip.x-s.hand.x)^2+(lip.y-s.hand.y)^2)
            else
                local x,y=s.hand.x,s.hand.y
                clearance=math.sqrt(math.max(k.x0-x,0,x-k.x1)^2+math.max(k.y0-y,0,y-k.y1)^2)
            end
            assert(clearance>.028,('%s: idle pinch only %.1f mm from slot %d'):format(kind,clearance*1000,i))
        end
        held=true;step(24);run(16);assert(s.mode=='pull',kind..': could not reach wheel-selected card')
        assert(#(s.hand-s.gripPoint)<.024,kind..': pinch missed selected edge')
        held=false;run(90);assert(s.mode=='hover' and #(s.hand-browse(s))<.002)
        commands.walletreset();step();cleared()
    end
    WalletRig.browseHand=browse
    local d=WalletCollection.saddle;local scene={design=d};local k=d.slots[1];local x=(k.x0+k.x1)/2
    assert(WalletRig.hitBand(scene,x,k.y0-.002)==1 and not WalletRig.hitBand(scene,x,k.y0-.006))
    assert(WalletRig.hitBand(scene,x,d.slots[4].y0)==4,'assist stole an exact cash hit')
    print('PASS: all eight browse margins, wheel selection without reach, pinch on press, retreat after reseat and bounded edge assist')
end

-- A missing style atlas can use the shared reach atlas; a missing required
-- asset must leave no camera/actor and release every requested dictionary.
do
    local has,request,release,notify=HasAnimDictLoaded,RequestAnimDict,RemoveAnimDict,lib.notify
    local seen,freed={},{}
    RequestAnimDict=function(d) seen[d]=(seen[d] or 0)+1 end
    RemoveAnimDict=function(d) freed[d]=(freed[d] or 0)+1 end
    local style=WalletCollection.loom.hands
    HasAnimDictLoaded=function(d)return d~=style end
    commands.walletpreview(0,{'loom'});run(80);assert(not camLive);run(60);assert(camLive)
    commands.walletreset();step();cleared()
    for _,d in ipairs({style,WalletSettings.hands,WalletSettings.pocket.dict}) do assert(seen[d]==1 and freed[d]==1) end
    local notices=0;lib.notify=function(n) assert(n.description==WalletL('wallet_stream_unavailable'));notices=notices+1 end
    HasAnimDictLoaded=function()return false end
    commands.walletpreview(0,{'loom'});run(420);cleared();assert(notices==1)
    HasAnimDictLoaded,RequestAnimDict,RemoveAnimDict,lib.notify=has,request,release,notify
    commands.walletpreview(0,{'loom'});run(4);assert(camLive);commands.walletreset();step();cleared()
end
-- Rigid motion of the wrist must propagate to the actual streamed cover, not
-- the camera. Check all folds AND all five mechanisms; never use camera updates
-- as a proxy for a correctly held wallet.
for _,kind in ipairs({'saddle','nocturne','fern','relay','facet','letter','lune','loom'}) do
    commands.walletpreview(0,{kind});run(120);local d=WalletCollection[kind]
    if d.mech then for i=1,4 do step(15);run(4) end end;run(140)
    local cover=named[d.models[d.mech and d.mech.primary or 'base']];local start=assert(matrices[cover]);local eye,aim,phase=pos,focus,blend
    local raw=GetPedBoneCoords;local shift,ang=zero,0
    local function rot(v)local c,s=math.cos(ang),math.sin(ang);return vector3(c*v.x-s*v.y,s*v.x+c*v.y,v.z) end
    GetPedBoneCoords=function(p,id,...)local q=raw(p,id,...);if p==actorId and id==WalletSettings.left then return rot(q)+shift end;return q end
    for i=1,120 do ang=.48*math.sin(i*.15);shift=X*(.03*math.sin(i*.17))+Z*(.016*math.cos(i*.1));blend=phase+.0003;step()
        local frame=matrices[cover];assert(#(frame.p-rot(start.p)-shift)<.00015 and #(frame.x-rot(start.x))<.001,kind..': cover slipped off wrist')
        assert(pos==eye and focus==aim and math.abs(blend-phase)<.00001,kind..': idle camera or reach followed the wrist')
    end
    GetPedBoneCoords=raw;commands.walletreset();step();cleared()
end
print('PASS: 8 moving wrists, 120 translated and rotated frames each; wallet follows, camera and resting reach stay put')

-- Seated sessions own a non-networked double, never the real ped or vehicle task.
do
    local car,seat,sitting,driveby=700,-1,true,false
    local vehicleAt,heading=zero,0
    local exists,matrix,bones=DoesEntityExist,GetEntityMatrix,GetPedBoneCoords
    local freeze,attach=FreezeEntityPosition,AttachEntityToEntity
    local function turn(q,a)local c,s=math.cos(a),math.sin(a);return vector3(c*q.x-s*q.y,s*q.x+c*q.y,q.z)end
    function DoesEntityExist(e)return e==700 or exists(e)end
    function IsPedInAnyVehicle(p,entering)return car~=0 end
    function IsPedSittingInAnyVehicle(p)return sitting end
    function GetVehiclePedIsIn(p,last)assert(p==1 and last==false);return car end
    function GetVehicleMaxNumberOfPassengers(v)assert(v==700);return 3 end
    function IsVehicleSeatFree(v,i)return i~=seat end
    function GetPedInVehicleSeat(v,i)assert(v==700);return i==seat and 1 or 0 end
    function IsPedDoingDriveby(p)return driveby end
    function FreezeEntityPosition(p,on)assert(p==actorId);if on then freeze(p,on) end end
    function AttachEntityToEntity(e,parent,...)if e==actorId then assert(parent==car and car==700)end;attach(e,parent,...)end
    function GetEntityMatrix(e)
        if e==car or (e==actorId and attached[e]==car) then return turn(Y,heading),turn(X,heading),Z,vehicleAt end
        return matrix(e)
    end
    function GetOffsetFromEntityGivenWorldCoords(e,x,y,z)
        local f,r,u,o=GetEntityMatrix(e);local q=vector3(x,y,z)-o;return vector3(dot(q,r),dot(q,f),dot(q,u))
    end
    function GetPedBoneCoords(p,id,...)
        local q=bones(p,id,...)
        if p==actorId and attached[p]==car and id==WalletSettings.left then return turn(q,heading)+vehicleAt end
        return q
    end
    for _,i in ipairs({-1,0,2}) do
        seat=i;vehicleAt=zero;heading=0;api.useWallet({slot=12});run(108);assert(camLive and attached[actorId]==700)
        local eye,aim,cover=pos,focus,B.p
        heading=1.2;vehicleAt=vector3(28,-42,1.5);step()
        assert(#(pos-turn(eye,heading)-vehicleAt)<.001 and #(focus-turn(aim,heading)-vehicleAt)<.001)
        assert(#(B.p-turn(cover,heading)-vehicleAt)<.001)
        step(i==-1 and 25 or 177);run(145);cleared()
    end
    commands.walletpreview();run(4);assert(camLive);seat=0;step();cleared()
    commands.walletpreview();run(4);assert(camLive);car=0;sitting=false;step();cleared()
    car=700;commands.walletpreview();assert(not api.isViewingWallet(),'opened halfway into a seat')
    sitting=true;commands.walletpreview();step();car=0;step();cleared() -- left during pose loading
    car=700;driveby=true;commands.walletpreview();assert(not api.isViewingWallet(),'opened during drive-by aim')
    print('PASS: driver and two passenger seats, moving/turning cabin, both close keys, seat change, exit and loading cancellation')
end
