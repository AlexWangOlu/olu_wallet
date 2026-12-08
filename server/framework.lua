-- Identity and payment adapters. Pin a provider for this resource lifetime: never
-- fall through to a different economy while the configured framework restarts.
local providers = { qbox = 'qbx_core', qb = 'qb-core', esx = 'es_extended' }
local mode = GetConvar('olu_wallet:framework', 'auto'):lower()
if mode == 'auto' then
    mode = 'standalone'
    for _, id in ipairs({'qbox', 'qb', 'esx'}) do
        local state = GetResourceState(providers[id])
        if state == 'started' or state == 'starting' then mode = id; break end
    end
end
assert(mode == 'standalone' or providers[mode], 'Unknown olu_wallet:framework')
WalletFramework = {name = mode}
print(('[olu_wallet] Framework: %s; inventory: %s'):format(mode,WalletProviders.inventory and 'ox_inventory' or 'pocket'))
local function player(src)
    if not providers[mode] or GetResourceState(providers[mode]) ~= 'started' then return end
    if mode == 'qbox' then return exports.qbx_core:GetPlayer(src) end
    if mode == 'qb' then return exports['qb-core']:GetCoreObject().Functions.GetPlayer(src) end
    return exports.es_extended:getSharedObject().GetPlayerFromId(src)
end
function WalletIdentity(src)
    if mode == 'standalone' then
        local inv = WalletItems:GetInventory(src)
        if not inv or not inv.player or type(inv.owner) ~= 'string' then return end
        -- Do not print a FiveM license identifier on a document.
        local key = 'standalone:cid:' .. inv.owner
        local id = GetResourceKvpInt(key)
        if id == 0 then id = GetResourceKvpInt('standalone:sequence') + 1; SetResourceKvpInt('standalone:sequence', id); SetResourceKvpInt(key, id) end
        return { citizenid = 'LS'..id, charinfo = { firstname = inv.player.name or GetPlayerName(src), lastname = '' }, metadata = {} }
    end
    local p = player(src); if not p then return end
    if mode ~= 'esx' then return p.PlayerData end
    local sex = p.get('sex')
    return { citizenid = WalletFramework.publicId(p.getIdentifier()), charinfo = { firstname = p.get('firstName') or p.getName(), lastname = p.get('lastName') or '', birthdate = p.get('dateofbirth'), gender = sex == 'm' and 0 or sex == 'f' and 1 or nil }, metadata = {} }
end
function WalletFramework.debit(src, account, amount)
    if mode == 'standalone' then return WalletItems:RemoveItem(src, 'money', amount) end
    local p = player(src); if not p then return false end
    if mode == 'esx' then
        local a = p.getAccount(account); if not a or a.money < amount then return false end
        p.removeAccountMoney(account, amount, 'wallet-boutique'); return true
    end
    return (p.Functions.GetMoney(account) or 0) >= amount and p.Functions.RemoveMoney(account, amount, 'wallet-boutique') == true
end
function WalletFramework.credit(src, account, amount)
    if mode == 'standalone' then return WalletItems:AddItem(src, 'money', amount) end
    local p = player(src); if not p then return false end
    if mode == 'esx' then if not p.getAccount(account) then return false end; p.addAccountMoney(account, amount, 'wallet-boutique-refund'); return true end
    return p.Functions.AddMoney(account, amount, 'wallet-boutique-refund') == true
end

-- ESX identifiers can contain a platform license. Give the visible card a local serial.
function WalletFramework.publicId(id)
    if mode ~= 'esx' or type(id) ~= 'string' or id:match('^LS%d+$') then return id end
    local key = 'esx:card:' .. id
    local n = GetResourceKvpInt(key)
    if n == 0 then n = GetResourceKvpInt('esx:sequence') + 1; SetResourceKvpInt('esx:sequence', n); SetResourceKvpInt(key, n) end
    return 'LS' .. n
end
