-- Passive, frame-scoped HUD. No NUI focus, cursor warping or server-side effects.
WalletHUD = {}
local H, C = WalletHUD, WalletSettings.edges
local dict = 'olu_wallet_edges'
local textures
local rails = {
    doc={{'inspect',.5,true},{'withdraw',.5,false}},
    cash={{'drop',.25,false},{'give',.75,false}},
}
local current
function H.hide(s)
    if current==s then current=nil;WalletHints.show('wallet',nil) end
end
function H.step(s,mode,near,label,credential,engaged)
    if s.exit or s.dialog then return H.hide(s) end
    current=s
    local step,actions,title='browse','stow'
    if not s.working then
        if mode=='opening' then
            step='cover'
            if s.design.mech and (not s.inspect or s.slot) then actions='clasp openWheel stow'
            elseif not s.design.mech and s.slot and s.inspect==1 then actions='turn stow' end
        elseif mode=='hover' then
            if s.hintSnapshot~=s.snapshot or s.hintVersion~=s.version then
                s.hintSnapshot,s.hintVersion,s.hintHasSlots=s.snapshot,s.version,false
                for _,slot in ipairs(s.design.slots) do
                    if WalletFlow.visible(s,slot) then s.hintHasSlots=true;break end
                end
            end
            local available=s.hintHasSlots
            actions=(available and 'cycle ' or '')..(near and 'pick ' or '')..(near and credential and s.slot and 'view ' or '')
                ..(s.slot and s.snapshot.loose and #s.snapshot.loose>0 and 'insert ' or '')..'stow'
            if label then title=WalletL('hint_browse')..' · '..label end
        elseif engaged then
            local edge=s.edge
            step=(s.design.slots[s.pick].category=='cash') and 'cash' or 'pull'
            local travel=edge and not edge.hot and (edge.mode=='doc' and 'edgeDoc ' or 'edgeCash ') or ''
            actions=travel..(edge and edge.hot or 'release')..' stow'
        end
    end
    WalletHints.show('wallet',step,actions,title)
end

local function assets()
    if textures then return end
    textures=CreateRuntimeTxd(dict)
    for _,name in ipairs({'veil','bloom','inspect','withdraw','drop','give'}) do
        CreateRuntimeTextureFromImage(textures,name,'web/textures/'..name..'.png')
    end
end
local function sprite(name,x,y,w,h,top,r,g,b,a)
    DrawSprite(dict,name,x,y,w,h,top and 0.0 or 180.0,r,g,b,math.floor(a+.5))
end
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end

-- All distances (including the neutral cash seam) are in fractions of screen HEIGHT.
-- Magnetism is a Schmitt trigger: enter near the edge, retreat farther to disarm.
function H.select(mode,x,y,gx,gy,aspect,last)
    local dx,dy=(x-gx)*aspect,y-gy
    if dx*dx+dy*dy<C.minDrag^2 then return end
    if mode=='doc' and y<=(last=='inspect' and C.release or C.enter) then return 'inspect' end
    local action
    if mode=='doc' then action='withdraw'
    elseif mode=='cash' and math.abs(x-.5)*aspect>C.cashSeam then action=x<.5 and 'drop' or 'give' end
    if action and 1-y<=(last==action and C.release or C.enter) then return action end
end

function H.drag(s,slot)
    local mode=s.slot and (WalletDocs.kind(slot) and 'doc' or slot.category=='cash' and 'cash')
    if not mode then s.edge=nil;return end
    local e=s.edge
    if not e or e.mode~=mode then e={mode=mode,fade=0};s.edge=e;assets() end
    local w,h=GetActiveScreenResolution();local aspect=math.max(w,1)/math.max(h,1)
    e.hot=H.select(mode,s.mx,s.my,s.grabMX,s.grabMY,aspect,e.hot)
    local blend=1-math.exp(-16*math.min(GetFrameTime(),.1))
    e.fade=e.fade+(1-e.fade)*blend
    local depth=C.depth
    if mode=='doc' then sprite('veil',.5,depth/2,1.,depth,true,255,255,255,208*e.fade) end
    sprite('veil',.5,1-depth/2,1.,depth,false,255,255,255,208*e.fade)
    local inset=math.max(.036,(1-GetSafeZoneSize())*.5+.018)
    for _,rail in ipairs(rails[mode]) do
        local id,anchor,top=rail[1],rail[2],rail[3];local hot=e.hot==id
        local heat=e[id] or 0;heat=heat+((hot and 1 or 0)-heat)*blend;e[id]=heat
        local width=mode=='cash' and .5 or 1.
        local x=anchor+clamp(s.mx-anchor,-.08*width,.08*width)*heat
        local y=inset+.012*(1-heat);if not top then y=1-y end
        local warm=(id=='drop' or id=='withdraw');local r,g,b=warm and 233 or 139,warm and 197 or 222,warm and 141 or 204
        sprite('bloom',anchor,top and depth/2 or 1-depth/2,width,depth,top,r,g,b,(28+135*heat)*e.fade)
        local size=.026+.006*heat
        sprite(id,x,y,size/aspect,size,true,255,249,233,(175+80*heat)*e.fade)
        -- Short registration mark lengthens as the action latches; not colour alone.
        DrawRect(x,top and y+size*.73 or y-size*.73,(.012+.03*heat)/aspect,.0018,r,g,b,math.floor((95+155*heat)*e.fade))
    end
    return e.hot
end
