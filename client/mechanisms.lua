-- Local-only mechanisms. Inventory authorization remains exclusively in WalletFlow/storage.
WalletMechanisms={aliases={}};local M=WalletMechanisms;local P=WalletPose
local function v(x,y,z)return vector3(x,y,z)end
local I={x=v(1,0,0),y=v(0,1,0),z=v(0,0,1),p=v(0,0,0)}
-- grip origin on palm, yaw/tilt, framing, drag direction (screen), selection lift, HUD.
local fits={
 relay={v(.008,.004,.002),137,6,v(.016,.001,.024),.30,0,-1,WalletL('lift_the_accordion_flap')},
 facet={v(.005,.002,.003),-14,4,v(.008,.021,.010),.29,0,-1,WalletL('push_the_slider')},
 loom={v(.027,.014,.001),-12,4,v(.000,.018,.013),.32,-1,0,WalletL('fan_out_the_cards')},
 letter={v(-.003,.004,.002),3,3,v(.034,.009,.012),.33,1,0,WalletL('pull_out_the_drawer')},
 lune={v(.004,.004,.008),-6,-65,v(.014,.022,.037),.31,0,-1,WalletL('release_the_clasp')},
}
local function basis(a)return {p=v(a[1],a[2],a[3]),x=v(a[4],a[5],a[6]),y=v(a[7],a[8],a[9]),z=v(a[10],a[11],a[12])}end
local function dir(b,q)return b.x*q.x+b.y*q.y+b.z*q.z end
local function compose(b,q)return {p=P.point(b,q.p),x=dir(b,q.x),y=dir(b,q.y),z=dir(b,q.z)}end
local data=json.decode(LoadResourceFile(GetCurrentResourceName(),'shared/mechanisms.json'))
for key,g in pairs(data) do
    local d=WalletCollection[key];local fit=fits[key];d.mech=g;g.fit=fit;M.aliases[g.name]=key;d.hands='ow6_grip_'..key;d.hinges={};d.models={};d.trifold=false
    g.primary=g.parts.base and 'base' or 'p0';g.pose={};g.keys={};for k,seq in pairs(g.poses)do g.pose[k]={basis(seq[1]),basis(seq[2]),basis(seq[3])} end
    for part in pairs(g.parts)do d.models[part]='ow6_'..key..'_'..part;g.keys[#g.keys+1]=part end
    g.coverModel=d.models[g.cover];d.slots={}
    for i,n in ipairs({0,1,6,7})do local part='card'..n;d.models[part]='ow6_'..key..'_'..part;d.slots[i]={model=d.models[part],category=n==7 and 'cash' or n==6 and 'id' or 'card',name=({WalletL('state_id'),WalletL('social_security_card'),WalletL('driver_license'),WalletL('cash')})[i],travel=.046} end
end
function M.spawn(s,spawn)
    local g=s.design.mech;s.pages={};s.rolls={};s.cards={};s.t=0;s.want=0;s.baseSlots={};s.localPose={};s.gus={}
    for _,k in ipairs(g.keys)do s.pages[k]=spawn(s.design.models[k]) end;s.body=s.pages[g.primary]
end
-- Tip the mouth towards the viewer only as the jaws separate; keep the base seated on the palm.
local function stageFrame(b,f,tiltDelta)
    local yaw,tilt=math.rad(f[2]),math.rad(f[3]+tiltDelta);local x=b.x*math.cos(yaw)+b.y*math.sin(yaw);local y=b.y*math.cos(yaw)-b.x*math.sin(yaw)
    return {p=P.point(b,f[1]),x=x,y=y*math.cos(tilt)+b.z*math.sin(tilt),z=b.z*math.cos(tilt)-y*math.sin(tilt)}
end
-- Use the exposed edge of the *moving* socket, not a fixed palm-space Y axis.
local function exitAxis(s,q,i)
    if s.kind=='letter' and i~=4 then return q.x end
    if s.kind=='relay' and i~=4 then return q.y*(-1) end
    return q.y
end
function M.place(s,b)
    if s.applied==s.t and s.placedLift==s.liftRevision and s.placedDetached==s.detached and P.sameFrame(s.placedBase,b) then return s.focusPoint end
    s.placedBase,s.placedLift,s.placedDetached=b,s.liftRevision,s.detached
    local g=s.design.mech;local root=stageFrame(b,g.fit,s.kind=='lune' and 41*P.ease(s.t) or 0);s.root=root;local t=s.t
    if s.applied~=t then
        for k,seq in pairs(g.pose)do local lo=t<=.5 and 1 or 2;s.localPose[k]=P.blend(seq[lo],seq[lo+1],2*t-(lo-1)) end;s.applied=t
    end
    for _,k in ipairs(g.keys)do
        local sample=g.parts[k].sample;local visible=not sample or sample==(t<.25 and 1 or t<.75 and 17 or 34)
        if sample and s.gus[k]~=visible then SetEntityVisible(s.pages[k],visible,false);s.gus[k]=visible end
        if visible then P.place(s.pages[k],compose(root,s.localPose[k] or I)) end
    end
    for i,k in ipairs(s.design.slots)do
        local q=compose(root,s.localPose['slot'..(i-1)]);local lift=(s.lifts and s.lifts[i]) or 0
        if i==4 and s.kind=='lune' then q.y,q.z=q.z,q.y*(-1) end
        if i==4 and s.kind=='loom' then q.p=q.p+q.y*.030 end -- exposed end of the note at the rear clip
        -- Draw slightly out of the sleeve to identify the wheel-selected card, never duplicate it.
        q.p=q.p+exitAxis(s,q,i)*(lift*.018)+q.z*(lift*.002);s.baseSlots[i]=q
        if s.detached~=i and s.cards[i] then P.place(s.cards[i],q) end
    end
    s.handle=P.point(root,s.localPose.handle.p);s.focusPoint=P.point(b,g.fit[4]);return s.focusPoint
end
function M.relative(b,p)local d=p-b.p;return v(d.x*b.x.x+d.y*b.x.y+d.z*b.x.z,d.x*b.y.x+d.y*b.y.y+d.z*b.y.z,d.x*b.z.x+d.y*b.z.y+d.z*b.z.z)end
function M.tip(s,i)
    local q=s.baseSlots[i];local long=(s.kind=='facet' or s.kind=='loom');local extent=i==4 and .015 or long and .040 or .024
    if s.kind=='letter' and i~=4 then return q.p+q.x*.039+q.y*((i-2)*.014) end
    return q.p+exitAxis(s,q,i)*extent
end
function M.extractVector(s,b,i)
    local q=s.baseSlots[i];return M.relative(b,b.p+exitAxis(s,q,i)*s.design.slots[i].travel+q.z*.003)
end
function M.pick(s)
    if s.selected and WalletFlow.visible(s,s.design.slots[s.selected]) then
        if (s.mx-s.wheelX)^2+(s.my-s.wheelY)^2<.013^2 then return s.selected end
        s.selected=nil
    end
    local best,dist=nil,.057^2;local aspect=GetAspectRatio(false)
    for i,k in ipairs(s.design.slots)do if WalletFlow.visible(s,k) then local p=M.tip(s,i);local ok,x,y=GetScreenCoordFromWorldCoord(p.x,p.y,p.z);local e=((x-s.mx)*aspect)^2+(y-s.my)^2;if ok and e<dist then best,dist=i,e end end end
    return best
end
function M.cycle(s,step,near)
    local slots=s.design.slots;local j=s.selected or near or (step>0 and 0 or 1)
    for _=1,#slots do j=(j-1+step)%#slots+1;if WalletFlow.visible(s,slots[j]) then s.selected=j;s.wheelX,s.wheelY=s.mx,s.my;return j end end;s.selected=nil
end
function M.wheel()
    -- 14/15: weapon wheel next/prev. 16/17 and 37 share the same keys; suppress them without counting twice.
    for _,c in ipairs({14,15,16,17,37})do DisableControlAction(0,c,true) end
    return WalletHints.pressed('wallet','up') and 1 or WalletHints.pressed('wallet','down') and -1 or 0
end
function M.openInput(s,step,held,pressed)
    local fit=s.design.mech.fit;local mx,my=s.mx,s.my
    if step~=0 then s.want=math.max(0,math.min(1,s.want+step*.25)) end
    if pressed then local h=s.handle;local ok,x,y=GetScreenCoordFromWorldCoord(h.x,h.y,h.z);if ok and ((mx-x)*GetAspectRatio(false))^2+(my-y)^2<.14^2 then s.dragHandle={mx,my,s.want};if s.kind=='loom' then local pivot=P.point(s.root,v(-.031,-.040,.015));local okp,px,py=GetScreenCoordFromWorldCoord(pivot.x,pivot.y,pivot.z);if okp then s.dragHandle.px,s.dragHandle.py=px,py end end end end
    if held and s.dragHandle then local a=s.dragHandle;local travel=((mx-a[1])*fit[6]+(my-a[2])*fit[7])/.15
        if a.px then local asp=GetAspectRatio(false);local x,y=(a[1]-a.px)*asp,a.py-a[2];local u,w=(mx-a.px)*asp,a.py-my;if x*x+y*y>.0002 then travel=math.atan(x*w-y*u,x*u+y*w)/math.rad(63) end end
        s.want=math.max(0,math.min(1,a[3]+travel))
    else s.dragHandle=nil end
end
function M.tick(s,dt)
    local a=1-math.exp(-dt*18);s.t=s.t+(s.want-s.t)*a;if math.abs(s.t-s.want)<.002 then s.t=s.want end
    s.lifts=s.lifts or {};for i,k in ipairs(s.design.slots)do local target=(s.selected==i and WalletFlow.visible(s,k) and not s.exit) and 1 or 0;local old=s.lifts[i] or 0;local value=old+(target-old)*a;if math.abs(target-value)<.0005 then value=target end;if value~=old then s.liftRevision=(s.liftRevision or 0)+1 end;s.lifts[i]=value end
end
