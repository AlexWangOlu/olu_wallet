local viewing = false
local function close()
	if viewing then
		viewing = false
		SetNuiFocus(false, false)
		SendNUIMessage({ permitViewer = false })
	end
end
RegisterCommand("walletpermits", function()
	if viewing then
		return close()
	end
	if IsNuiFocused() or WalletStudioPanel.busy() or exports.olu_wallet:isViewingWallet() then
		return
	end
	viewing = true
	SetNuiFocus(true, true)
	SendNUIMessage({ permitViewer = true, lang = GetConvar("olu_wallet:locale", "en") })
end, false)
RegisterNUICallback("permitClose", function(_, cb)
	close()
	cb(true)
end)
RegisterNUICallback("permitDesk", function(body, cb)
	if type(body) ~= "table" or (not viewing and not WalletStudioPanel.isAdmin()) then
		return cb({ ok = false, error = "denied" })
	end
	if viewing and body.op ~= "mine" and body.op ~= "view" and body.op ~= "blob" then
		return cb({ ok = false, error = "denied" })
	end
	local ok, r = pcall(lib.callback.await, "olu_wallet:permits", false, body)
	cb(ok and r or { ok = false, error = "service" })
end)
AddEventHandler("onResourceStop", function(r)
	if r == GetCurrentResourceName() then
		close()
	end
end)
RegisterNetEvent("esx:onPlayerLogout", close)
AddEventHandler("QBCore:Client:OnPlayerUnload", close)
