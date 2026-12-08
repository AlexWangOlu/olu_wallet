WalletPresentation={read=function()end}
-- Run from the resource root: lua5.4 tests/inspect.lua
local mode,started,answer='builtin',false,nil
local notified,shown=0,0
exports={olu_wallet={resolveForInspect=function(_,src,a)
    if src==7 and a.slot==2 then return {name='id_card',metadata={record={kind='state'},subject=src}} end
end},bl_idcard={inspectItem=function()shown=shown+1;if answer=='absent' then error('no export') end;return answer end}}
function GetConvar()return mode end
function GetResourceState()return started and 'started' or 'missing' end
function TriggerClientEvent(event,src,rec,self)assert(event=='olu_wallet:inspect:read' and src==7 and rec.kind=='state' and self);notified=notified+1 end
dofile('server/inspection.lua')
local function open()return WalletInspect.open(7,'id_card',{slot=2}) end
assert(not WalletInspect.open(7,'driver_license',{slot=2}) and not WalletInspect.open(7,'id_card',{slot=9}))
assert(open() and notified==1 and shown==0);mode='bl';assert(open() and notified==2 and shown==0)
started=true;answer='absent';assert(open() and notified==3 and shown==1)
answer=true;assert(open() and notified==3 and shown==2);answer=false;assert(not open() and notified==3 and shown==3)
print('PASS: item verification, built-in reader, missing resource/export, explicit accept and denial')
