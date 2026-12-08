-- Remote shells carry no document texture or data. State is cosmetic, never used for verification.
if not WalletCredentialDesk.enabled or not WalletCredentialDesk.showToOthers then return end
local peers = {}
local model = `ow_field_reader`
local function remove(id)
	local e = peers[id]
	if e and DoesEntityExist(e) then
		DeleteEntity(e)
	end
	peers[id] = nil
end
CreateThread(function()
	LocalPlayer.state:set("oluWalletReader", false, true)
	while true do
		local seen = {}
		local here = GetEntityCoords(PlayerPedId())
		local requested = false
		for _, player in ipairs(GetActivePlayers()) do
			if player ~= PlayerId() then
				local id = GetPlayerServerId(player)
				local ped = GetPlayerPed(player)
				if ped ~= 0 and #(GetEntityCoords(ped) - here) < 24 and Player(id).state.oluWalletReader == true then
					seen[id] = true
					if not peers[id] or not IsEntityAttachedToEntity(peers[id], ped) then
						remove(id)
						RequestModel(model)
						requested = true
						if HasModelLoaded(model) then
							local p = GetEntityCoords(ped)
							local o = CreateObjectNoOffset(model, p.x, p.y, p.z, false, false, false)
							if o ~= 0 then
								SetEntityAsMissionEntity(o, true, true)
								SetEntityCollision(o, false, false)
								AttachEntityToEntity(
									o,
									ped,
									GetPedBoneIndex(ped, 57005),
									0.094,
									0.018,
									0.003,
									0.,
									-88.,
									-90.,
									false,
									false,
									false,
									false,
									2,
									true
								)
								peers[id] = o
							end
						end
					end
				end
			end
		end
		for id in pairs(peers) do
			if not seen[id] then
				remove(id)
			end
		end
		if requested and HasModelLoaded(model) then
			SetModelAsNoLongerNeeded(model)
		end
		Wait(900)
	end
end)
AddEventHandler("onResourceStop", function(r)
	if r == GetCurrentResourceName() then
		for id in pairs(peers) do
			remove(id)
		end
	end
end)
