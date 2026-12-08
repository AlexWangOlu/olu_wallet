local generation=0
RegisterNetEvent('olu_wallet:inspect:read',function(r,self)
    if source~=65535 or type(r)~='table' then return end
    generation=generation+1;local id=generation
    local photo=r.kind~='social' and (r.portrait or (self and WalletPortrait.read(PlayerPedId())))
    if id~=generation then return end
    local fields={{title=table.concat({r.first or '',r.last or ''},' '),description=r.number or '—',icon='id-card'}}
    if photo then fields[1].image=photo end
    for _,k in ipairs({'birth','issued','expiry','status','vehicleClass'}) do
        if r[k] then fields[#fields+1]={title=WalletL(k),description=tostring(r[k])} end
    end
    lib.registerContext({id='olu_wallet:credential',title=WalletL(r.kind),options=fields});lib.showContext('olu_wallet:credential')
end)
AddEventHandler('QBCore:Client:OnPlayerUnload',function()generation=generation+1 end);RegisterNetEvent('esx:onPlayerLogout',function()generation=generation+1 end)
