-- View-dependent RGBA impostor of the actual YDR mesh: one independent texture per nearby
-- holder. No global AddReplaceTexture collisions, no networked camera/clone or per-frame RPC.
local key='olu:walletView';local slots,peers,retry={},{},{};local nonce=0;local P=WalletPose
local function release(s)peers[s.owner]=nil;slots[s.i]=nil;if s.dui then DestroyDui(s.dui) end end
local function send(s,data)if s.dui then SendDuiMessage(s.dui,json.encode(data)) end end
local function load(owner,pid,n,idx)
    nonce=nonce+1;local s={n=nonce,rev=math.abs(n),owner=owner,pid=pid,i=idx,open=n<0};peers[owner]=s;slots[idx]=s;retry[owner]=GetGameTimer()+2500
    CreateThread(function()local ok,look=pcall(lib.callback.await,'olu_wallet:view:look',false,owner,s.rev);if peers[owner]~=s then return end;if not ok or not look or not WalletAtelier.styles[look.kind] then return release(s) end
        s.look=look;look.finish._style=WalletAtelier.styles[look.kind];s.dui=CreateDui(('https://cfx-nui-%s/atelier/peer.html?instance=%d'):format(GetCurrentResourceName(),s.n),320,320);s.deadline=GetGameTimer()+10000
    end)
end
local function find(n)for _,s in pairs(peers)do if s.n==n then return s end end end
RegisterNUICallback('peerReady',function(b,cb)local s=find(b.instance);cb(true);if s and s.look then send(s,{look=s.look,open=s.open}) end end)
local dict;RegisterNUICallback('peerSize',function(b,cb)local s=find(b.instance);cb(true);if s and s.dui and type(b.side)=='number' and b.side>.04 and b.side<.65 then
    if not s.tex then dict=dict or CreateRuntimeTxd('ow7_peer');s.tex=CreateRuntimeTextureFromDuiHandle(dict,'p'..s.i,GetDuiHandle(s.dui)) end;s.side=b.side;s.deadline=nil
end end)
CreateThread(function()while true do local now=GetGameTimer();local pos=GetEntityCoords(PlayerPedId());local candidates={};for _,pid in ipairs(GetActivePlayers())do if pid~=PlayerId() then local owner=GetPlayerServerId(pid);local ped=GetPlayerPed(pid);local d=#(pos-GetEntityCoords(ped));if d<12 and not IsEntityDead(ped) then local n=Player(owner).state[key];if type(n)=='number' and n~=0 then candidates[#candidates+1]={owner,pid,n,d} end end end end
    table.sort(candidates,function(a,b)return a[4]<b[4]end);local keep={};for i=1,math.min(#candidates,8)do local c=candidates[i];keep[c[1]]=c end
    for owner,s in pairs(peers)do local c=keep[owner];if c then s.stowing=Player(owner).state['olu:walletStow']==s.rev end;if not c or math.abs(c[3])~=s.rev or (s.deadline and now>s.deadline) then release(s) elseif s.open~=(c[3]<0) then s.open=c[3]<0;send(s,{open=s.open}) end end
    for owner,c in pairs(keep)do if not peers[owner] and now>=(retry[owner] or 0) then for i=1,8 do if not slots[i] then load(owner,c[2],c[3],i);break end end end end;for owner,t in pairs(retry)do if now>t and not keep[owner] then retry[owner]=nil end end;Wait(350) end end)
local function tri(a,b,c,tex,u,v,x,y,h,j)DrawSpritePoly(a.x,a.y,a.z,b.x,b.y,b.z,c.x,c.y,c.z,255,255,255,255,'ow7_peer',tex,u,v,1.,x,y,1.,h,j,1.)end
local function render(s,eye,now)
    if not s.tex or not NetworkIsPlayerActive(s.pid) then return end;local ped=GetPlayerPed(s.pid);local bone=s.stowing and WalletSettings.right or WalletSettings.left;local point=GetPedBoneCoords(ped,bone,.057,.021,.015);local wrist=GetPedBoneCoords(ped,bone,0.,0.,0.);local along=GetPedBoneCoords(ped,bone,.1,0.,0.)-wrist;local across=GetPedBoneCoords(ped,bone,0.,.1,0.)-wrist
    local right=P.unit(along*.73-across*.68,GetEntityForwardVector(ped));local up=P.unit(P.cross(along,across),vector3(0,0,1));local f=P.cross(up,right)
    local mechanism=WalletCollection[s.look.kind].mech;if mechanism then local fit=mechanism.fit;local yaw,tilt=math.rad(fit[2]),math.rad(fit[3]+(s.look.kind=='lune' and s.open and 41 or 0));right,f=right*math.cos(yaw)+f*math.sin(yaw),f*math.cos(yaw)-right*math.sin(yaw);f,up=f*math.cos(tilt)+up*math.sin(tilt),up*math.cos(tilt)-f*math.sin(tilt) end
    local n=P.unit(eye-point,f);local horizontal=P.unit(P.cross(up,n),right);local vertical=P.cross(n,horizontal);local function dot(a,b)return a.x*b.x+a.y*b.y+a.z*b.z end
    if now>=(s.next or 0) then local a=math.atan(dot(n,f),dot(n,right));local h=math.asin(math.min(1,math.max(-1,dot(n,up))));if not s.a or math.abs(a-s.a)+math.abs(h-s.h)>.028 then send(s,{az=a,el=h});s.a=a;s.h=h end;s.next=now+90 end
    local dx,dy=horizontal*(s.side*.5),vertical*(s.side*.5);local tl,tr,br,bl=point-dx+dy,point+dx+dy,point+dx-dy,point-dx-dy;local t='p'..s.i;tri(tl,bl,tr,t,0,0,0,1,1,0);tri(tr,bl,br,t,1,0,0,1,1,1)
end
CreateThread(function()while true do if next(peers) then local eye=GetFinalRenderedCamCoord();local now=GetGameTimer();for _,s in pairs(peers)do render(s,eye,now) end;Wait(0) else Wait(300)end end end)
AddEventHandler('onResourceStop',function(r)if r==GetCurrentResourceName() then for _,s in pairs(peers)do release(s) end end end)
