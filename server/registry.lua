-- Registry storage boundary. Only the server ever sees the complete ledger.
local C=WalletStudio
local key='studio:registry:v1'
local raw=GetResourceKvpString(key)
local db=raw and assert(json.decode(raw),'Unreadable studio registry') or {revision=0,sequence=0,stations={},counts={driver=0,state=0,social=0},history={}}
assert(type(db.stations)=='table' and type(db.history)=='table' and db.counts,'Invalid studio registry')
db.daily=db.daily or {}
db.shop=db.shop or {id='boutique',name=WalletBoutique.title,pos=WalletBoutique.pos,active=true,blip=WalletMap.defaults(true)}
for _,s in pairs(db.stations)do s.blip=s.blip or WalletMap.defaults(false) end
local S={db=db};StudioRegistry=S
function S.log(actor,action,subject)
    db.revision=db.revision+1
    table.insert(db.history,1,{at=os.time(),actor=actor,action=action,subject=subject})
    db.history[C.historyLimit+1]=nil
    SetResourceKvp(key,json.encode(db))
end
function S.name(p) return ('%s %s'):format(p.charinfo.firstname or '',p.charinfo.lastname or '') end
function S.locations(public)
    local rows={};for _,v in pairs(db.stations) do if not public or v.active then rows[#rows+1]=v end end
    table.sort(rows,function(a,b)return a.id<b.id end);return rows
end
function S.portrait(record)
    if record.kind~='social' and type(record.photoId)=='string' and record.photoId:match('^P%d+$') then
        return GetResourceKvpString('studio:issued-photo:'..record.photoId)
    end
end
function S.snapshot()
    local players={}
    for _,id in ipairs(GetPlayers()) do
        local p=WalletIdentity(tonumber(id));if p then players[#players+1]={id=tonumber(id),cid=p.citizenid,name=S.name(p),photo=GetResourceKvpInt('studio:photo-at:'..p.citizenid)} end
    end
    table.sort(players,function(a,b)return a.name<b.name end)
    local week={};local today=os.time();for i=6,0,-1 do
        local date=os.date('!%Y-%m-%d',today-i*86400);week[#week+1]={date=date,n=db.daily[date] or 0}
    end
    return {ok=true,week=week,pressPrices=WalletCredentials.prices(),revision=db.revision,players=players,shop=db.shop,stations=S.locations(false),counts=db.counts,history=db.history}
end

function StudioRegistry.present(src,id,role)
    local st=type(id)=='string' and StudioRegistry.db.stations[id];local ped=GetPlayerPed(src)
    if not st or (st.role or "office")~=(role or "office") or not st.active or ped==0 or GetPlayerRoutingBucket(src)~=0 then return end
    return #(GetEntityCoords(ped)-vector3(st.pos.x,st.pos.y,st.pos.z))<=3.0 and WalletIdentity(src)
end
