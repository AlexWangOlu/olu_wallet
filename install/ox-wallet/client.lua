-- Own inventory only: no character, groups, money or slot data sent by the client.
CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(250) end
    while not PlayerData.loaded do TriggerServerEvent('olu_wallet_inventory:ready');Wait(3500) end
end)
RegisterNetEvent('QBCore:Client:OnPlayerUnload',client.onLogout)
RegisterNetEvent('QBCore:Client:OnPlayerLoaded',function()TriggerServerEvent('olu_wallet_inventory:ready')end)
RegisterNetEvent('olu_wallet_inventory:groups',function(groups)client.setPlayerData('groups',groups)end)
