-- Palm-space transforms, folding and cursor hit tests. No inventory or camera lifecycle ownership.
local S,P,M=WalletSettings,WalletPose,WalletMechanisms
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
local function dot(a,b)return a.x*b.x+a.y*b.y+a.z*b.z end
local function project(p) return GetScreenCoordFromWorldCoord(p.x,p.y,p.z) end
local function bone(p,id) return GetPedBoneCoords(p,id,0.,0.,0.) end
local function offset(s,i) local k=s.design.slots[i];return vector3(k.dx,k.dy,k.dz) end
local function socket(s,i)
    if s.design.mech then s.detached=nil;s.placedBase=nil;return end
    local k=s.design.slots[i];local v=k.at
    AttachEntityToEntity(s.cards[i],s.pages[k.page],0,v[1],v[2],v[3],0.,0.,0.,false,false,false,false,2,true)
end
local function fold(s,clip) if clip=='close' and not s.design.mech then
        local frame=s.inspect or math.min(36,1+(GetGameTimer()-s.foldStartedAt)*.024);s.closeFrom=frame<36 and frame or nil
    end
    s.fold=clip;s.foldStartedAt=GetGameTimer() end
-- Blender's seven short pivots roll the spine around the stacked leather. The
-- cover, stitching and pockets are ONE rigid drawable per leaf; the card is its child.
local function placeLeaves(s,b)
    local age=(GetGameTimer()-s.foldStartedAt)*(s.fold=='close' and 32/S.closeMs or .024)
    local f=s.fold=='close' and math.min(80,48+age) or math.min(36,1+age)
    if s.fold=='close' and s.closeFrom then f=math.max(1,s.closeFrom-age) end
    if s.inspect and s.fold~='close' then f=s.inspect end
    if s.leafFrame==f and P.sameFrame(s.leafBase,b) then return end
    s.leafFrame,s.leafBase=f,b
    P.place(s.body,{x=b.x,y=b.y,z=b.z,p=b.p+b.x*s.design.baseX})
    local i=math.floor(f);local t=f-i
    for _,h in ipairs(s.design.hinges) do
        local q=h.curve[i]+((h.curve[i+1] or h.curve[i])-h.curve[i])*t
        local p=b.p+b.x*h.anchor;local x,z
        for j=1,7 do
            local c,sn=math.cos(q*j),math.sin(q*j);x=b.x*c-b.z*sn;z=b.x*sn+b.z*c
            P.place(s.rolls[h.page][j],{x=x,y=b.y,z=z,p=p+x*(h.step*.5)});p=p+x*h.step
        end
        P.place(s.pages[h.page],{x=x,y=b.y,z=z,p=p+x*h.tail})
    end
end
-- Position AND orientation come from the support wrist on this rendered frame.
-- Only the leather-to-palm distance and the facing of the frozen double are invariant.
local function supportFrame(s)
    local p=s.actor;local up=vector3(0,0,1)
    if not s.supportRight then
        local body=P.frame(p);s.supportRight=P.unit(vector3(body.x.x,body.x.y,0),body.x)
        s.forward=P.cross(up,s.supportRight)
    end
    local wrist=bone(p,S.left)
    local longitudinal=GetPedBoneCoords(p,S.left,.1,0.,0.)-wrist
    local lateral=GetPedBoneCoords(p,S.left,0.,.1,0.)-wrist
    local x=P.unit(longitudinal*.73-lateral*.68,s.supportRight)
    local z=P.unit(P.cross(longitudinal,lateral),P.unit(up*.8-s.forward*.6,up));local y=P.cross(z,x)
    if not s.pad then
        local clearance=.023
        for _,id in ipairs({0x104a,0x105a,0x102a,0x103a}) do
            clearance=math.max(clearance,dot(GetPedBoneCoords(p,id,.019,0.,0.)-wrist,z)+.008)
        end
        if s.design.trifold or s.kind=='lune' then
            clearance=math.max(clearance,dot(GetPedBoneCoords(p,0x0ffa,.017,0.,0.)-wrist,z)+.009)
        end
        s.pad=clamp(clearance+.007,.023,.095)
    end
    local base={x=x,y=y,z=z,p=wrist+x*.098+y*.091+z*s.pad}
    return base
end
local function stage(s)
    local base=supportFrame(s)
    if s.design.mech then M.place(s,base) else placeLeaves(s,base) end
    if not s.eye then
        s.focus=s.design.mech and s.focusPoint or P.point(base,vector3(s.design.focus,.024,.01))
        s.eye=s.focus+vector3(0,0,s.design.mech and s.design.mech.fit[5] or s.design.trifold and .384 or .345)-s.forward*.048
        if s.vehicle then
            -- Store framing on the double, not the animated wrist or the road.
            s.cabinEye=GetOffsetFromEntityGivenWorldCoords(s.actor,s.eye.x,s.eye.y,s.eye.z)
            s.cabinFocus=GetOffsetFromEntityGivenWorldCoords(s.actor,s.focus.x,s.focus.y,s.focus.z)
        end
        SetCamCoord(s.cam,s.eye.x,s.eye.y,s.eye.z);PointCamAtCoord(s.cam,s.focus.x,s.focus.y,s.focus.z)
    elseif s.vehicle and s.rendering then
        local cabin=P.frame(s.actor)
        s.eye=P.point(cabin,s.cabinEye);s.focus=P.point(cabin,s.cabinFocus)
        SetCamCoord(s.cam,s.eye.x,s.eye.y,s.eye.z);PointCamAtCoord(s.cam,s.focus.x,s.focus.y,s.focus.z)
    end
    return base
end
-- Intersect the screen ray with the printed card plane, in metres relative to the socket.
local function pointer(s,b,home)
    SetMouseCursorThisFrame()
    if not s.mx then
        local ok,hx,hy=project(home);if not ok then return vector3(0,0,.015),false end
        SetCursorLocation(hx,hy);s.mx,s.my=hx,hy
    else s.mx=clamp(GetControlNormal(0,239),.02,.98);s.my=clamp(GetControlNormal(0,240),.03,.97) end

    local origin,dir=GetWorldCoordFromScreenCoord(s.mx,s.my)

    local d=dot(dir,b.z);if math.abs(d)<.001 then return vector3(0,0,.015),false end
    local t=dot(home-origin,b.z)/d;if t<0 then return vector3(0,0,.015),false end
    local v=origin+dir*t-home;local x,y=dot(v,b.x),dot(v,b.y)
    if s.design.mech then return vector3(clamp(x,-.105,.15),clamp(y,-.08,.14),0),s.mode=='hover' and M.pick(s) end
    local hit
    for i,k in ipairs(s.design.slots) do
        if WalletFlow.visible(s,k) and x>=k.x0 and x<=k.x1 and y>=k.y0 and y<=k.y1 then hit=i;break end
    end
    return vector3(clamp(x,-.105,.15),clamp(y,-.08,.14),0),hit
end

WalletRig = {
    clamp = clamp,
    dot = dot,
    project = project,
    bone = bone,
    offset = offset,
    socket = socket,
    fold = fold,
    placeLeaves = placeLeaves,
    stage = stage,
    pointer = pointer,
}
