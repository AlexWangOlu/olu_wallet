-- Local set and camera only. No task, freeze or facial override is applied to the player's ped.
WalletStudioCamera={};local C=WalletStudioCamera
function C.release(s)
    if s.cam then
        local other=GetRenderingCam();if other==s.cam or not DoesCamExist(other) then RenderScriptCams(false,false,0,true,false) end
        if DoesCamExist(s.cam) then DestroyCam(s.cam,false) end;s.cam=nil
    end
    if s.model and DoesEntityExist(s.model) then if IsEntityFocus(s.model) then ClearFocus() end;DeleteEntity(s.model) end;s.model=nil
end
local function compose(s,ped,dist,lower)
    local head=GetPedBoneCoords(ped,31086,0.,0.,0.);local f=GetEntityForwardVector(ped)
    local z=head.z-lower;local x,y=head.x,head.y
    if ped==s.model then x=x+s.pan*.0015;z=z+s.lift*.0015 end
    SetCamCoord(s.cam,x+dist*f.x,y+dist*f.y,z+.015)
    PointCamAtCoord(s.cam,x,y,z)
end
function C.dialogue(s)
    s.cam=CreateCam('DEFAULT_SCRIPTED_CAMERA',true);assert(DoesCamExist(s.cam),'dialogue camera')
    s.camGrace=GetGameTimer()+900;compose(s,s.actor,1.32,.11);SetCamFov(s.cam,37.);RenderScriptCams(true,true,550,true,false)
end
function C.pose(s)
    local p=s.model;FreezeEntityPosition(p,s.locked);SetPedCanHeadIk(p,not s.locked)
    SetPedCanPlayAmbientAnims(p,not s.locked);SetPedCanPlayGestureAnims(p,not s.locked)
    SetPedLodMultiplier(p,5.0);SetFacialIdleAnimOverride(p,'mood_'..s.mood..'_1',s.dict)
    -- Use the actual facial pose track rather than only changing the background idle.
    local hasPose=(s.dict=='facials@gen_male@base' and s.mood~='excited') or s.mood=='normal'
    s.clip=(hasPose and 'pose_' or 'mood_')..s.mood..'_1'
    TaskPlayAnim(p,s.dict,s.clip,8.,-8.,-1,49,1.,false,false,false)
    PlayFacialAnim(p,s.clip,s.dict);s.pin=s.locked;ForcePedAiAndAnimationUpdate(p,false,false)
end
function C.live(s)
    C.release(s);local p=ClonePed(s.ped,false,false,true);assert(p and p~=0 and p~=s.ped,'studio double unavailable');s.model=p
    SetEntityAsMissionEntity(p,true,true);SetBlockingOfNonTemporaryEvents(p,true);SetEntityCollision(p,false,false);SetEntityHasGravity(p,false);SetEntityInvincible(p,true)
    -- Keep the set near the player for streaming, below the map and clear of the clerk and walls.
    local pos=GetEntityCoords(s.ped);SetEntityCoordsNoOffset(p,pos.x,pos.y,math.min(pos.z-24.,-100.),false,false,false);SetEntityHeading(p,180.);SetPedCanRagdoll(p,false);ForcePedAiAndAnimationUpdate(p,false,false)
    SetFocusEntity(p);C.pose(s);s.cam=CreateCam('DEFAULT_SCRIPTED_CAMERA',true);assert(DoesCamExist(s.cam),'portrait camera')
    s.camGrace=GetGameTimer()+900;s.width=nil;compose(s,p,1.30,.045);C.frame(s);RenderScriptCams(true,false,0,true,false)
end
function C.frame(s)
    if not s.model or not DoesEntityExist(s.model) then return end
    local x,y=GetActualScreenResolution()
    if s.pin and IsEntityPlayingAnim(s.model,s.dict,s.clip,3) then
        SetEntityAnimCurrentTime(s.model,s.dict,s.clip,.50);SetEntityAnimSpeed(s.model,s.dict,s.clip,0.);s.pin=false
    end
    if x~=s.width or y~=s.height then
        s.width,s.height=x,y;local ratio=x/math.max(1,y)
        -- Project the final 24° square crop into the visible CSS frame, not the entire viewport.
        local fraction=ratio<=4/3 and math.min(.54,.62*ratio) or math.min(.64,.56*ratio)
        if s.mode=='exposing' then fraction=math.min(1.,ratio) end
        SetCamFov(s.cam,math.deg(2*math.atan(math.tan(math.rad(12))/(s.zoom*.01*math.max(.1,fraction)))))
    end
    compose(s,s.model,1.30,.045)
    local p=GetEntityCoords(s.model);local z=p.z;local b=p.y+.7;local l,r=p.x-4,p.x+4
    DrawPoly(l,b,z-3,r,b,z-3,r,b,z+4,118,118,118,255);DrawPoly(r,b,z+4,l,b,z+4,l,b,z-3,118,118,118,255)
    DrawLightWithRange(p.x-.6,p.y-.8,z+1.,250,244,236,3.,6.);DrawLightWithRange(p.x+.6,p.y-.7,z+.8,230,234,246,3.,4.)
end
