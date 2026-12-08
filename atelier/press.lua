-- Each grid is in the rigid part's own coordinates (0.1 mm); no free-floating world sprites.
WalletPress={};local D=WalletPress;local dui,txd,texture,ready,session,baked,epoch=nil,nil,nil,false,nil,nil,0
local function publish()if session and ready then SendDuiMessage(dui,json.encode({layers=session.layers,epoch=epoch})) end end
function D.close()session=nil;baked=nil;epoch=epoch+1 end
function D.open(s,layers)
    D.close();if not layers or #layers==0 then return end;session={wallet=s,layers=layers}
    if not dui then dui=CreateDui(('https://cfx-nui-%s/atelier/press.html'):format(GetCurrentResourceName()),1024,512) end;publish()
end
RegisterNUICallback('pressReady',function(_,cb)ready=true;cb(true);publish()end)
RegisterNUICallback('pressPainted',function(data,cb)
    cb(true);if not session or data.epoch~=epoch then return end
    if not texture then txd=CreateRuntimeTxd('ow6_press');texture=CreateRuntimeTextureFromDuiHandle(txd,'atlas',GetDuiHandle(dui)) end
    local patches={};for i,b in ipairs(session.layers)do local verts,tri={},{};local g=b.grid
        for j=0,35 do if g[j*3+1]~=9999 then verts[j]={v=vector3(g[j*3+1],g[j*3+2],g[j*3+3])*.0001,u=((i-1)%4+(1+254*(j%6)/5)/256)/4,t=(math.floor((i-1)/4)+(1+254*math.floor(j/6)/5)/256)/2} end end
        local function add(a,b,c)if verts[a] and verts[b] and verts[c] then tri[#tri+1]={verts[a],verts[b],verts[c]} end end
        for y=0,4 do for x=0,4 do local j=y*6+x;add(j,j+6,j+1);add(j+1,j+6,j+7) end end
        patches[i]={part=b.part,verts=verts,tri=tri}
    end;baked=patches
end)
function D.draw(s)
    if not baked or not session or session.wallet~=s then return end;local poses={}
    for _,b in ipairs(baked)do local e=s.pages[b.part];if e then local f=poses[e] or WalletPose.frame(e);poses[e]=f
        for _,v in pairs(b.verts)do v.p=WalletPose.point(f,v.v) end
        for _,t in ipairs(b.tri)do local a,c,d=t[1],t[2],t[3];DrawSpritePoly(a.p.x,a.p.y,a.p.z,c.p.x,c.p.y,c.p.z,d.p.x,d.p.y,d.p.z,255,255,255,s.fadeAlpha or 255,'ow6_press','atlas',a.u,a.t,1.,c.u,c.t,1.,d.u,d.t,1.) end
    end end
end
AddEventHandler('onResourceStop',function(r)if r==GetCurrentResourceName() then D.close();if dui then DestroyDui(dui)end end end)
