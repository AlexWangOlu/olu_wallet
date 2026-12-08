-- Provider contracts and cash conservation. No running FXServer required.
local cfg, states, kv = 'auto', {}, {}
function GetConvar() return cfg end
function GetResourceState(k) return states[k] or 'missing' end
function GetResourceKvpInt(k) return kv[k] or 0 end
function SetResourceKvpInt(k,v) kv[k]=v end
local function boot(mode, resources)
    cfg,states=mode,resources;dofile('server/framework.lua');return WalletFramework
end
local bank=500
local p={PlayerData={citizenid='C1',charinfo={firstname='Rose'}},Functions={GetMoney=function()return bank end,
 RemoveMoney=function(_,n)bank=bank-n;return true end,AddMoney=function(_,n)bank=bank+n;return true end}}
local xp={getIdentifier=function()return 'char2:license:test' end,get=function(key)return ({firstName='Rose',lastName='Doe',sex='f'})[key] end,
 getAccount=function()return {money=bank} end,removeAccountMoney=function(_,n)bank=bank-n end,addAccountMoney=function(_,n)bank=bank+n end}
exports={qbx_core={GetPlayer=function()return p end},['qb-core']={GetCoreObject=function()return {Functions={GetPlayer=function()return p end}}end},
 es_extended={getSharedObject=function()return {GetPlayerFromId=function()return xp end}end},ox_inventory={GetInventory=function()return {owner='license:test',player={name='Player'}}end,
 RemoveItem=function(_,_,item,n)assert(item=='money');if bank<n then return false end;bank=bank-n;return true end,AddItem=function(_,_,item,n)assert(item=='money');bank=bank+n;return true end}}
WalletProviders={inventory=true};WalletItems=exports.ox_inventory
for _,row in ipairs({{'qbox',{qbx_core='started',['qb-core']='started'}},{'qb',{['qb-core']='started'}},{'esx',{es_extended='started'}},{'standalone',{}}}) do
 local f=boot('auto',row[2]);assert(f.name==row[1]);assert(WalletIdentity(5).citizenid)
 assert(not f.debit(5,'bank',501) and bank==500);assert(f.debit(5,'bank',150) and bank==350);assert(f.credit(5,'bank',150) and bank==500)
 if f.name=='standalone' then assert(WalletIdentity(5).citizenid=='LS1') end
 if f.name=='esx' then assert(f.publicId(WalletIdentity(5).citizenid)=='LS1') end
end
local f=boot('qb',{es_extended='started'});assert(not WalletIdentity(5) and not f.debit(5,'bank',1))
dofile('server/scatter.lua');for amount=1,29 do for failAt=1,6 do
 local count,parts,angles=0,0,{};local paid=WalletScatter.place(amount,function(n,a,d)
  count=count+1;if failAt==count then return end;assert(n>=1 and math.type(n)=='integer' and not angles[a] and d>0 and math.abs(a)<90);angles[a]=true;parts=parts+n;return count
 end);assert(paid==parts and paid<=amount);if failAt>math.min(amount,5) then assert(paid==amount and count==math.min(amount,5)) end
end end
print('PASS: four identities, auto priority, debit/refund, stopped provider, scatter distribution and partial failure')
