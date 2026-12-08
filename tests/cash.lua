-- Exercise the actual server action ticket, debit and refund across two physical slots.
local calls,items,piles={}, {}, {};local failAt=0;local sequence=0
local ox={};exports=setmetatable({ox_inventory=ox},{__call=function()end})
WalletProviders={inventory=true};WalletItems=ox
WalletAtelier={items={olu_saddle_wallet='saddle'}}
lib={callback={register=function(n,f)calls[n]=f end},string={random=function()sequence=sequence+1;return tostring(sequence)end}}
function WalletIdentity()return {citizenid='A'}end
function WalletL(key)return key=='cash_partial' and '%d / %d' or key end
function Player()return {state={}}end
function GetEntityHealth()return 200 end
function GetPlayerPed()return 1 end
function GetPlayerRoutingBucket()return 0 end
local airborne,landed=false,false
function GetPlayers()return {'1'} end
function TriggerClientEvent(e,viewer,src,targets)assert(e=='olu_wallet:cash:flight' and #targets==5 and viewer==src);airborne=true;landed=false end
function Wait(ms)assert(ms>=1400 and airborne and ox:Search()==14);landed=true end
function GetGameTimer()return 100 end
function GetEntityHeading()return 0 end
function AddEventHandler()end
function joaat()return 1 end
local mt={__len=function()return 0 end,__sub=function(a,b)return vector3(a.x-b.x,a.y-b.y,a.z-b.z)end,__add=function(a,b)return {x=a.x+b.x,y=a.y+b.y,z=a.z+b.z}end}
function vector3(x,y,z)return setmetatable({x=x,y=y,z=z},mt)end
function GetEntityCoords()return vector3(0,0,12)end
function ox:GetSlot(_,slot)return items[slot]end
function ox:GetInventoryItems()return items end
function ox:Search()return items[2].count+items[68].count end
function ox:RemoveItem(_,name,n,meta,slot) local it=items[slot];assert(it.name==name and it.metadata==meta and it.count>=n);it.count=it.count-n;return true end
function ox:AddItem(_,name,n,meta,slot)local it=items[slot];assert(it.name==name and it.metadata==meta);it.count=it.count+n;return true end
function ox:CustomDrop(_,list,spot)assert(landed);if failAt==#piles+1 then error('simulated drop failure') end;assert(spot.y>0 and list[1][1]=='money');piles[#piles+1]=list[1][2];return 'drop'..#piles end

dofile('server/scatter.lua');dofile('server/inventory.lua')
for fail=1,6 do
 failAt=fail;piles={};items={[1]={name='olu_saddle_wallet',metadata={oluWalletId='OW1'}},[2]={name='money',count=4,metadata={a=1}},[68]={name='money',count=10,metadata={a=2}}}
 local s=calls['olu_wallet:open'](1,1);local ok,msg=calls['olu_wallet:act'](1,s.token,'drop',nil,12);assert(ok==(fail>1));local sum=0;for _,n in ipairs(piles)do sum=sum+n end
 assert(sum+ox:Search()==14);assert(#piles==math.min(5,fail-1));if fail==6 then assert(sum==12)end
 assert(not calls['olu_wallet:act'](1,s.token,'drop',nil,12));assert(sum+ox:Search()==14)
end
print('PASS: scatter commits five independent drops; partial failures conserve cash and tickets cannot be reused')
