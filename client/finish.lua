-- Only one locally held wallet is rendered. Never leave a texture replacement on the next item.
WalletFinish={};local F=WalletFinish;local bound={};local dui,ready,pending,tex,tiles;local loaded={};local epoch=0
function F.close()WalletPress.close();epoch=epoch+1;for _,b in ipairs(bound)do RemoveReplaceTexture(b[1],b[2])end;bound={};pending=nil end
local function bind(model,orig,dict,texture)AddReplaceTexture(model,orig,dict,texture);bound[#bound+1]={model,orig}end
local function tile(hex)
    if not tiles then tiles=CreateRuntimeTxd('ow5_swatches') end
    if not loaded[hex] then loaded[hex]=CreateRuntimeTextureFromImage(tiles,'d'..hex,'web/textures/dye-'..hex..'.png') end
    return 'd'..hex
end
local function paint()
    if not pending or not ready or not IsDuiAvailable(dui) then return end
    if not tex then tex=CreateRuntimeTextureFromDuiHandle(CreateRuntimeTxd('ow5_print'),'cover',GetDuiHandle(dui))end
    SendDuiMessage(dui,json.encode({finish=pending.finish,style=pending.style,epoch=epoch}))
end
RegisterNUICallback('atelierPainted',function(data,cb)
    if pending and data.epoch==epoch and not pending.bound then bind(pending.model,pending.prefix..'09','ow5_print','cover');pending.bound=true end;cb(true)
end)
function F.open(s)
    F.close();local v=WalletAtelier.validate(s.kind,s.snapshot.finish);if not v then return end
    WalletPress.open(s,v.layers);local d=s.design;local style=WalletAtelier.styles[s.kind];local own='at_'..s.kind..'_';local source='ow4_'..style.base:sub(1,1)..'_'
    for part,model in pairs(d.models)do if not part:match('^card') then
        local prefix=(s.kind~=style.base or part=='right') and own or source
        if not part:match('roll$') then bind(model,prefix..'02','ow5_swatches',tile(v.inner))end
        bind(model,prefix..'01','ow5_swatches',tile(v.outer))
    end end
    pending={finish=v,model=d.mech and d.mech.coverModel or d.models.right,prefix=own,style=style}
    if not dui then dui=CreateDui(('https://cfx-nui-%s/web/cover.html'):format(GetCurrentResourceName()),512,512) end;paint()
end
RegisterNUICallback('atelierSurfaceReady',function(_,cb)ready=true;cb(true);paint()end)
AddEventHandler('onResourceStop',function(r)if r==GetCurrentResourceName() then F.close();if dui then DestroyDui(dui)end end end)
