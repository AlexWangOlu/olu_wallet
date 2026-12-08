WalletDocs={};local D=WalletDocs
local active;local pool={}
local byIndex={[6]='driver',[0]='state',[1]='social'}
local labels={driver=WalletL('driver_license'),state=WalletL('state_id'),social=WalletL('social_security_card_59')}
function D.kind(slot) return byIndex[tonumber(slot.model:match('_card(%d+)$'))] end
function D.label(slot) return labels[D.kind(slot)] end
local function newFace(kind,dict,side)
    local dui=CreateDui(('https://cfx-nui-%s/docs/index.html?surface=wallet&kind=%s&side=%s&lang=%s'):format(GetCurrentResourceName(),kind,side or "front",WalletLanguage),800,500)
    return {dui=dui,dict=dict,kind=kind}
end
local function release(f)
    if f.orig then RemoveReplaceTexture(f.orig,f.tex) end
    if f.dui and IsDuiAvailable(f.dui) then SendDuiMessage(f.dui,json.encode({kind=f.kind})) end
    f.orig=nil;f.bound=false;f.sent=nil
end
local function head(owner,ped)
    CreateThread(function()local image=WalletPortrait.read(ped);if not owner.dead then owner.photo=image end end)
end
local function pump(owner)
    CreateThread(function()
        while not owner.dead do
            for k,f in pairs(owner.faces) do
                if IsDuiAvailable(f.dui) then
                    if not f.bound and f.ready then
                        if not f.texture then
                            local rt=CreateRuntimeTxd(f.dict);f.texture=CreateRuntimeTextureFromDuiHandle(rt,'front',GetDuiHandle(f.dui))
                        end
                        f.bound=true
                        if f.orig then AddReplaceTexture(f.orig,f.tex,f.dict,'front') end
                    end
                    local rec=owner.records[f.kind]
                    if rec and f.ready and (not f.sent or f.photo~=owner.photo) then
                        rec=table.clone(rec);if rec.selfPortrait and f.kind~='social' and not f.back then rec.portrait=rec.portrait or owner.photo end
                        if f.back then rec={kind=f.kind,lang=WalletLanguage,printRef=rec.printRef,first=rec.first,last=rec.last,issued=rec.issued,number=rec.number,impressions=rec.impressions} end;SendDuiMessage(f.dui,json.encode(rec));f.sent=true;f.photo=owner.photo
                    end
                end
            end
            Wait(550)
        end
    end)
end
local function dispose(owner)
    if not owner then return end;owner.dead=true
    for _,f in pairs(owner.faces) do release(f) end
    if owner.head then UnregisterPedheadshot(owner.head) end
end
function D.close() dispose(active);active=nil end
function D.open(s)
    D.close();local a={faces={},records=s.snapshot.docs};active=a
    local needsPhoto=false
    for _,k in ipairs(s.design.slots) do local kind=D.kind(k);if kind and a.records[kind] then
        local f=pool[kind] or newFace(kind,'ow_docs_'..kind);pool[kind]=f
        needsPhoto=needsPhoto or (kind~='social' and a.records[kind].selfPortrait)
        local key=kind..':back';local back=pool[key] or newFace(kind,'ow_docs_reverse_'..kind,'back');pool[key]=back
        back.back=true;back.orig=k.model;back.tex='ow_doc_reverse';a.faces[key]=back
        a.faces[kind]=f;f.orig=k.model;f.tex=s.design.printPrefix..'print'..k.model:match('(%d+)$')
    end end
    if needsPhoto then head(a,s.ped) end
    if next(a.faces) then pump(a) end
end
local function reset() D.close() end
RegisterNetEvent('QBCore:Client:OnPlayerUnload',reset);RegisterNetEvent('esx:onPlayerLogout',reset)
AddEventHandler('onResourceStop',function(name) if name==GetCurrentResourceName() then
    reset();for _,f in pairs(pool) do DestroyDui(f.dui) end;pool={}
end end)


RegisterNUICallback('walletFaceReady',function(data,cb)
    local f=pool[data.kind..(data.side=="back" and ":back" or "")];if f then f.ready=true;f.sent=nil end;cb(true)
end)
