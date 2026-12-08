-- The callback source is the applicant: there is deliberately no target or approval argument.
local S=StudioRegistry
local last={}
lib.callback.register('olu_wallet:studio:collect',function(src,id,kind)
    local p=S.present(src,id)
    if not p or not WalletStudio.kinds[kind] then return false,WalletL('visit_an_open_office') end
    local now=GetGameTimer()
    if last[src] and now-last[src]<1800 then return false,WalletL('already_collected') end
    last[src]=now
    local result=S.issue({kind=kind,target=src,cid=p.citizenid},S.name(p),S.db.stations[id].name)
    return result.ok,result.ok and (WalletL('collected')..' '..WalletStudio.kinds[kind].label) or result.error
end)
AddEventHandler('playerDropped',function()last[source]=nil end)
