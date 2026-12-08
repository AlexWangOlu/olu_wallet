-- Optional ox_inventory bridge for a new QB/standalone installation. Do not
-- install alongside an existing inventory bridge or onto a running economy.
local Inventory = require 'modules.inventory.server'
local db = require 'modules.mysql.server'
local provider = GetConvar('olu_wallet:framework','auto')
local qb = provider == 'qb' or provider == 'auto' and GetResourceState('qb-core') == 'started'
assert(qb or provider=='standalone' or provider=='auto', 'Use the built-in esx/qbx ox_inventory bridge for this framework')
local core = qb and exports['qb-core']:GetCoreObject()
db.setup({ user={table='olu_inventory_players',col='owner'}, vehicle={table='olu_inventory_vehicles',col='plate'} })
local inflight, last = {}, {}
local function identity(src)
    if core then
        local p=core.Functions.GetPlayer(src);if not p then return end
        local d=p.PlayerData;local c=d.charinfo;local groups={}
        for _,g in pairs({d.job,d.gang}) do if g and g.name then groups[g.name]=g.grade.level end end
        return {source=src,identifier='qb:'..d.citizenid,name=c.firstname..' '..c.lastname,groups=groups,dateofbirth=c.birthdate,sex=c.gender}
    end
    local license=GetPlayerIdentifierByType(src,'license');if not license then return end
    return {source=src,identifier=license,name=GetPlayerName(src),groups={}}
end
local function load(src)
    if inflight[src] or Inventory(src) then return end
    local p=identity(src);if not p then return end
    local marker={};inflight[src]=marker
    local ok,why=pcall(function()
        MySQL.insert.await('INSERT IGNORE INTO olu_inventory_players (owner) VALUES (?)',{p.identifier})
        local now=identity(src);if inflight[src]~=marker or not now or now.identifier~=p.identifier then return end
        server.setPlayerInventory(p)
    end)
    if inflight[src]==marker then inflight[src]=nil end
    if not ok then print('[ox wallet bridge] inventory load failed: '..tostring(why)) end
end
RegisterNetEvent('olu_wallet_inventory:ready',function()
    local src=source;local now=GetGameTimer();if last[src] and now-last[src]<2500 then return end;last[src]=now;load(src)
end)
AddEventHandler('playerDropped',function()inflight[source]=nil;last[source]=nil end)
if core then
    AddEventHandler('QBCore:Server:PlayerLoaded',function(p)load(p.PlayerData.source)end)
    AddEventHandler('QBCore:Server:OnPlayerUnload',function(src)inflight[src]=nil;last[src]=nil;server.playerDropped(src)end)
    local function group(src)
        local inv=Inventory(src);local p=identity(src);if inv and p then inv.player.groups=p.groups;TriggerClientEvent('olu_wallet_inventory:groups',src,p.groups) end
    end
    AddEventHandler('QBCore:Server:OnJobUpdate',group);AddEventHandler('QBCore:Server:OnGangUpdate',group)
end
function server.hasLicense(inv,key)
    local p=core and core.Functions.GetPlayer(inv.id)
    return p and (p.PlayerData.metadata.licences or {})[key]==true or false
end
