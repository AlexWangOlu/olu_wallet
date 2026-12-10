local zh = WalletLanguage=="zh"
local function note(s)
	lib.notify({ description = s })
end
local vendorBusy = false
function WalletCredentialDesk.talk(p)
	if vendorBusy then
		return
	end
	vendorBusy = true
	local ok, err = xpcall(function()
		local tiers, kinds = {}, {}
		local prices = lib.callback.await("olu_wallet:press:prices", false, p.station)
		if not prices then return note(WalletL("reader_order_declined_check_price_space_and_location")) end
		local descriptions = {"press_rough", "press_fine", "press_master"}
		for i, price in ipairs(prices) do
			tiers[i] = {
				value = tostring(i),
				label = ({ WalletL("reader_quick_print"), WalletL("reader_fine_print"), WalletL("reader_master_print") })[i]
					.. "   ·   $"
					.. price .. " · " .. WalletL(descriptions[i]),
			}
		end
		for _, k in ipairs({ "state", "driver", "social" }) do
			kinds[#kinds + 1] = { value = k, label = WalletStudio.kinds[k].label }
		end
		local a = lib.inputDialog(p.title, {
			{ type = "select", label = WalletL("reader_stock"), options = tiers, default = "1", required = true },
			{ type = "select", label = WalletL("reader_document"), options = kinds, default = "driver", required = true },
			{ type = "input", label = WalletL("reader_given_name"), required = true, max = 24 },
			{ type = "input", label = WalletL("reader_surname"), required = true, max = 24 },
		})
		if a then
			local tier = tonumber(a[1])
			local done, reason = lib.callback.await("olu_wallet:press:buy", false, p.station, tier, a[2], a[3], a[4], prices[tier])
			if reason == "press_price_changed" then return note(WalletL(reason)) end
			note(
				done and WalletL("reader_document_collected")
					or WalletL("reader_order_declined_check_price_space_and_location")
			)
		end
	end, debug.traceback)
	vendorBusy = false
	if not ok then
		print("[olu_wallet] vendor: " .. err)
	end
end
local session, txd, lcd, lcdReady
local read = { "combat@aim_variations@pistol", "var_a" }
local sight = { "combat@aim_variations@pistol", "var_c" }
local function dropCam(s)
	if s.cam then
		RenderScriptCams(false, false, 0, true, false)
		DestroyCam(s.cam, false)
		s.cam = nil
	end
end
local function cam(s, fov)
	if not s.cam then
		s.cam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
		SetCamNearClip(s.cam, 0.012)
		SetCamUseShallowDofMode(s.cam, false)
		SetCamDofStrength(s.cam, 0.)
		SetCamMotionBlurStrength(s.cam, 0.)
		RenderScriptCams(true, false, 0, true, false)
	end
	SetCamFov(s.cam, fov)
	return s.cam
end
-- One physical screen. The read camera inherits the same animated matrix as
-- the LCD mesh; no HUD replica, no per-frame sampled camera transform.
local function readCam(s)
	if s.cam then
		return
	end
	local c = cam(s, 16.)
	SetCamNearClip(c, 0.31)
	SetCamDofPlanes(c, 0.01, 0.02, 1., 2.)
	HardAttachCamToEntity(c, s.obj, -90., 0., 0., 0., 0.014, 0.50, true)
end
local function touch(s)
	SetMouseCursorActiveThisFrame()
	DisableControlAction(0, 1, true)
	DisableControlAction(0, 2, true)
	if not WalletHints.pressed('reader','primary') then
		return
	end
	local origin, dir = GetWorldCoordFromScreenCoord(GetDisabledControlNormal(0, 239), GetDisabledControlNormal(0, 240))
	local f, r, n, pos = GetEntityMatrix(s.obj)
	local center = pos + f * 0.014 + n * 0.06755
	local denom = dot(dir, n)
	if math.abs(denom) < 0.00001 then
		return
	end
	local t = dot(center - origin, n) / denom
	if t < 0 then
		return
	end
	local delta = origin + dir * t - center
	local u, v = 0.5 + dot(delta, r) / 0.061, 0.5 - dot(delta, f) / 0.099
	if u >= 0 and u <= 1 and v >= 0 and v <= 1 then
		SendDuiMessage(s.dui, json.encode({ touch = { u = u, v = v } }))
	end
end
local function optic(s)
	local c = cam(s, 41.)
	local t = math.min(GetFrameTime() * 60, 3)
	DisableControlAction(0, 1, true)
	DisableControlAction(0, 2, true)
	s.yaw = s.yaw - GetDisabledControlNormal(0, 1) * 7 * t
	s.pitch = math.max(-55., math.min(55., s.pitch - GetDisabledControlNormal(0, 2) * 6 * t))
	SetEntityHeading(s.ped, s.yaw)
	local lens = GetOffsetFromEntityInWorldCoords(s.obj, 0., 0.089, 0.054)
	local previous = s.eye
	s.eye = (not previous or #(previous - lens) > 0.5) and lens
		or previous + (lens - previous) * (1. - math.exp(-12. * GetFrameTime()))
	SetCamCoord(c, s.eye.x, s.eye.y, s.eye.z)
	SetCamRot(c, s.pitch, 0., s.yaw, 2)
end
local function reticle(progress)
	local ratio = GetAspectRatio(false)
	local x, y = 0.095 / ratio, 0.065
	local r, g, b = progress > 0 and 86 or 225, progress > 0 and 228 or 224, progress > 0 and 155 or 210
	for _, u in ipairs({ -1, 1 }) do
		for _, v in ipairs({ -1, 1 }) do
			DrawRect(0.5 + u * (x - 0.009 / ratio), 0.5 + v * y, 0.018 / ratio, 0.0025, r, g, b, 225)
			DrawRect(0.5 + u * x, 0.5 + v * (y - 0.009), 0.0025 / ratio, 0.020, r, g, b, 225)
		end
	end
	DrawRect(0.5, 0.5, 0.003 / ratio, 0.003, r, g, b, 210)
	if progress > 0 then
		DrawRect(0.5 - x + x * progress, 0.5 + y + 0.014, 2 * x * progress, 0.003, r, g, b, 240)
	end
end

local function close(s)
	if not s or s ~= session then
		return
	end
	WalletHints.show('reader',nil)
	session = nil
	if s.visible then
		LocalPlayer.state:set("oluWalletReader", false, true)
	end
	if s.bound then
		RemoveReplaceTexture("ow_reader_display", "ows_live_lcd")
	end
	dropCam(s)
	if s.clip then
		StopAnimTask(s.ped, s.clip[1], s.clip[2], -4.)
	end
	for _, obj in pairs({ device = s.obj, card = s.card, practiceCard = s.practiceCard, clone = s.clone }) do
		if DoesEntityExist(obj) then
			DeleteEntity(obj)
		end
	end
	if s.dui then
		SendDuiMessage(s.dui, json.encode({ readerState = { zh = zh } }))
	end
end
local function pose(s, a)
	lib.requestAnimDict(a[1], 2500)
	if session == s then
		if s.clip and s.clip ~= a then
			StopAnimTask(s.ped, s.clip[1], s.clip[2], -4.)
		end
		TaskPlayAnim(s.ped, a[1], a[2], 4., -4., -1, a == read and 1 or 49, 0., false, false, false)
		s.settleAt = a == read and GetGameTimer() + 350 or nil
		s.clip = a
	end
	RemoveAnimDict(a[1])
end
local function attach(s, model, bone, pos, rot, network)
	local h = joaat(model)
	lib.requestModel(h, 3000)
	if session ~= s then
		SetModelAsNoLongerNeeded(h)
		return
	end
	local v = GetEntityCoords(s.ped)
	local o = CreateObjectNoOffset(h, v.x, v.y, v.z, network, false, false)
	SetModelAsNoLongerNeeded(h)
	assert(o ~= 0, "could not spawn reader prop")
	SetEntityAsMissionEntity(o, true, true)
	SetEntityCollision(o, false, false)
	AttachEntityToEntity(
		o,
		s.ped,
		GetPedBoneIndex(s.ped, bone),
		pos.x,
		pos.y,
		pos.z,
		rot.x,
		rot.y,
		rot.z,
		false,
		false,
		false,
		false,
		2,
		true
	)
	return o
end
local function panel(s, show)
	if session ~= s then
		return
	end
	s.focus = show
	if not show then
		dropCam(s)
	end
	if s.dui then
		SendDuiMessage(s.dui, json.encode({ readerState = s.state }))
	end
end
local function point(o, x, y, z)
	return GetOffsetFromEntityInWorldCoords(o, x, y, z)
end
local function candidate(s)
	local best, target, token, where = math.huge
	local function consider(ped, card, sid, key)
		if not card or not DoesEntityExist(card) or not DoesEntityExist(ped) then
			return
		end
		local lo, hi = GetModelDimensions(GetEntityModel(card))
		local mid = (lo + hi) * 0.5
		local p = point(card, mid.x, mid.y, mid.z)
		if
			#(GetEntityCoords(s.ped) - p) > WalletCredentialDesk.range or not HasEntityClearLosToEntity(s.ped, ped, 17)
		then
			return
		end
		local on, x, y = GetScreenCoordFromWorldCoord(p.x, p.y, p.z)
		if not on then
			return
		end
		local dx, dy = math.abs(x - 0.5) * GetAspectRatio(false), math.abs(y - 0.5)
		if dx < 0.095 and dy < 0.065 and dx + dy < best then
			best, target, token, where = dx + dy, sid, key, p
		end
	end
	if s.clone then
		consider(s.clone, s.practiceCard, -1, s.practiceSlot)
	end
	for _, id in ipairs(GetActivePlayers()) do
		if id ~= PlayerId() then
			local sid = GetPlayerServerId(id)
			local show = Player(sid).state["bl_idcard:show"]
			if type(show) == "table" and show.pose == "flash" then
				local ok, card = pcall(function()
					return exports.bl_idcard:presentedProp(sid, show.token)
				end)
				if ok then
					consider(GetPlayerPed(id), card, sid, show.token)
				end
			end
		end
	end
	return target, token, where
end
local function perform(s, mode, key, token)
	if session ~= s then
		return
	end
	s.aim = false
	s.target, s.token, s.hit, s.sampleAt, s.lockAt = nil, nil, nil, nil, nil
	s.untilRelease = true
	s.state.result = { status = "reading" }
	panel(s, false)
	if mode == "inventory" then
		local kind
		for _, v in ipairs(s.state.cards) do
			if v.slot == key then
				kind = v.kind
			end
		end
		local k = ({ driver = 6, state = 0, social = 1 })[kind]
		if not k then
			return close(s)
		end
		s.card = attach(s, "ow4_saddle_card" .. k, 18905, vec3(0.09, 0.02, 0.015), vec3(0., 90., -16.), false)
	end
	s.laser = GetGameTimer() + 520
	Wait(520)
	if session ~= s then
		return
	end
	pose(s, read)
	if session ~= s then
		return
	end
	panel(s, true)
	PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
	if mode == "practice" and GetGameTimer() - (s.ticketAt or 0) > 75000 then
		local fresh = lib.callback.await("olu_wallet:reader:open", false,s.entry)
		if session ~= s then
			return
		end
		if not fresh or not fresh.practice then
			return close(s)
		end
	end
	local result =
		lib.callback.await("olu_wallet:reader:scan", false, mode == "practice" and "inventory" or mode, key, token)
	if session ~= s then
		return
	end
	if s.card then
		DeleteEntity(s.card)
		s.card = nil
	end
	if result and type(result.photoBytes) == "number" and result.photoBytes <= 70000 then
		local parts = {}
		for offset = 1, result.photoBytes, 4096 do
			local data = lib.callback.await("olu_wallet:reader:photo", false, offset)
			if session ~= s then
				return
			end
			if type(data) ~= "string" or #data ~= math.min(4096, result.photoBytes - offset + 1) then
				parts = nil
				break
			end
			parts[#parts + 1] = data
		end
		if parts then
			result.portrait = table.concat(parts)
		end
	end
	local fresh = lib.callback.await("olu_wallet:reader:open", false,s.entry)
	if session ~= s then
		return
	end
	if not fresh then
		return close(s)
	end
	s.ticketAt = GetGameTimer()
	s.state.cards = fresh.cards or {}
	s.state.presented = fresh.presented or s.clone ~= nil
	if not s.state.presented then
		s.state.mode = "inventory"
	end
	s.state.result = result or { status = "lost" }
	panel(s, true)
	s.busy = false
end
local function guard(s, fn)
	local ok, err = xpcall(fn, debug.traceback)
	if not ok then
		close(s)
		print("[olu_wallet] field reader: " .. err)
	end
end
local function practice(s)
	local slot, kind
	for _, v in ipairs(s.state.cards) do
		if v.kind == "state" then
			slot, kind = v.slot, v.kind
			break
		end
		if v.kind == "driver" then
			slot, kind = v.slot, v.kind
		end
	end
	if not slot then
		note(WalletL("reader_carry_a_loose_state_id_or_license_first"))
		return false
	end
	local ped = s.ped
	local p = GetOffsetFromEntityInWorldCoords(ped, 0., 1.5, 0.)
	local npc = ClonePed(ped, GetEntityHeading(ped) + 180., false, false)
	if npc == 0 then
		return false
	end
	s.clone = npc
	SetEntityAsMissionEntity(npc, true, true)
	SetEntityCoordsNoOffset(npc, p.x, p.y, p.z, false, false, false)
	SetEntityHeading(npc, GetEntityHeading(ped) + 180.)
	SetBlockingOfNonTemporaryEvents(npc, true)
	SetEntityInvincible(npc, true)
	FreezeEntityPosition(npc, true)
	local dict, clip = "bl_idcard_anim", "show"
	if not DoesAnimDictExist(dict) then
		dict, clip = "cellphone@", "cellphone_text_read_base"
	end
	lib.requestAnimDict(dict, 2500)
	if session ~= s then
		return false
	end
	TaskPlayAnim(npc, dict, clip, 8., -4., -1, 49, 0., false, false, false)
	RemoveAnimDict(dict)
	local h = joaat(kind == "state" and "ow4_saddle_card0" or "ow4_saddle_card6")
	lib.requestModel(h, 3000)
	if session ~= s then
		SetModelAsNoLongerNeeded(h)
		return false
	end
	local card = CreateObjectNoOffset(h, p.x, p.y, p.z, false, false, false)
	SetModelAsNoLongerNeeded(h)
	if card == 0 then
		return false
	end
	s.practiceCard = card
	s.practiceSlot = slot
	SetEntityAsMissionEntity(card, true, true)
	SetEntityCollision(card, false, false)
	AttachEntityToEntity(
		card,
		npc,
		GetPedBoneIndex(npc, 28422),
		0.,
		0.,
		0.025,
		0.,
		90.,
		0.,
		false,
		false,
		false,
		false,
		2,
		true
	)
	s.expires = GetGameTimer() + 600000
	s.ticketAt = GetGameTimer()
	s.state.presented = true
	s.state.mode = "aim"
	return true
end
RegisterNUICallback("readerReady", function(_, cb)
	lcdReady = true
	cb(true)
	if session and session.dui then
		panel(session, session.focus)
	end
end)
local function open(training, entry)
	if not WalletCredentialDesk.enabled or session or IsNuiFocused() or not IsGameplayCamRendering() or exports.olu_wallet:isViewingWallet() then
		return
	end
	local s = { entry=entry or (training and "practice" or "command"), ped = PlayerPedId(), expires = GetGameTimer() + 85000 }
	session = s
	guard(s, function()
		local response = lib.callback.await("olu_wallet:reader:open", false,s.entry)
		if session ~= s then
			return
		end
		if not response then
			close(s)
			return note(
				WalletL("reader_reader_and_duty_authorization_required")
			)
		end
		s.state = {
			cards = response.cards or {},
			zh = zh,
			presented = response.presented,
			mode = response.presented and "aim" or "inventory",
		}
		if training == true then
			if not response.practice then
				close(s)
				return note(WalletL("reader_administrator_access_required"))
			end
			if not practice(s) then
				return close(s)
			end
		end
		s.obj = attach(s, "ow_field_reader_local", 57005, vec3(0.094, 0.018, 0.003), vec3(0., -88., -90.), false)
		if not s.obj then
			return
		end
		pose(s, read)
		if session ~= s then
			return
		end
		if not lcd then
			lcd = CreateDui(
				("https://cfx-nui-%s/web/reader.html?surface=prop"):format(GetCurrentResourceName()),
				960,
				1536
			)
		end
		s.dui = lcd
		local untilMs = GetGameTimer() + 8000
		while session == s and (not IsDuiAvailable(lcd) or not lcdReady) and GetGameTimer() < untilMs do
			Wait(20)
		end
		if session ~= s then
			return
		end
		if not lcdReady or not IsDuiAvailable(lcd) then
			close(s)
			DestroyDui(lcd)
			lcd = nil
			lcdReady = false
			txd = nil
			return note(WalletL("reader_reader_display_unavailable_try_again"))
		end
		if not txd then
			txd = CreateRuntimeTxd("ow_reader_rt")
			CreateRuntimeTextureFromDuiHandle(txd, "lcd", GetDuiHandle(lcd))
		end
		AddReplaceTexture("ow_reader_display", "ows_live_lcd", "ow_reader_rt", "lcd")
		s.bound = true
		LocalPlayer.state:set("oluWalletReader", WalletCredentialDesk.showToOthers, true)
		s.visible = true
		s.ready = true
		panel(s, true)
		SetTimeout(500, function()
			if session == s then
				SendDuiMessage(s.dui, json.encode({ readerState = s.state }))
			end
		end)
		while session == s do
			if
				IsEntityDead(s.ped)
				or PlayerPedId() ~= s.ped
				or GetGameTimer() > s.expires
				or not DoesEntityExist(s.obj)
				or IsPauseMenuActive()
			then
				close(s)
				break
			end
			local actions='readerStow'
			if s.focus then
				actions=s.state.presented and not s.busy and 'tap aim readerStow' or 'tap readerStow'
			elseif s.aim then
				actions=s.raised and 'lower readerStow' or 'aim readerStow'
			end
			WalletHints.show('reader',s.aim and 'aiming' or 'reading',actions)
			if not IsUsingKeyboard(0) and WalletHints.pressed('reader','readerBack') then close(s);break end
			local o = s.obj
			DisablePlayerFiring(PlayerId(), true)
			for _, k in ipairs({ 24, 25, 37, 140, 141, 142, 257, 237, 238 }) do
				DisableControlAction(0, k, true)
			end
			local held = WalletHints.held('reader','secondary')
			if not held then
				s.untilRelease = false
			end
			if s.focus and held and not s.untilRelease and not s.busy and s.state.presented then
				s.aim = true
				s.busy = true
				panel(s, false)
			end
			if s.focus then
				DisableControlAction(0, 30, true)
				DisableControlAction(0, 31, true)
				if s.settleAt and GetGameTimer() >= s.settleAt and IsEntityPlayingAnim(s.ped, read[1], read[2], 3) then
					SetEntityAnimSpeed(s.ped, read[1], read[2], 0.)
					s.settleAt = nil
				end
				readCam(s)
				touch(s)
			elseif s.aim then
				if held then
					if not s.raised then
						local rot = GetGameplayCamRot(2)
						s.yaw, s.pitch = GetEntityHeading(s.ped), math.max(-45., math.min(45., rot.x))
						s.raised = true
						s.eye = nil
						pose(s, sight)
						if session ~= s then
							break
						end
					end
					optic(s)
					local now = GetGameTimer()
					if now >= (s.sampleAt or 0) then
						local id, tok, hit = candidate(s)
						if id ~= s.target or tok ~= s.token then
							s.lockAt = now
						end
						s.target, s.token, s.hit = id, tok, hit
						s.sampleAt = now + 45
					end
					local progress = s.target and math.min(1, (now - (s.lockAt or now)) / math.max(1,WalletCredentialDesk.lockMs)) or 0
					reticle(progress)
					if s.hit then
						local start = point(o, 0, 0.082, 0.052)
						DrawLine(start.x, start.y, start.z, s.hit.x, s.hit.y, s.hit.z, 240, 45, 30, 175)
					end
					if progress >= 1 then
						local id, tok = s.target, s.token
						s.aim = false
						s.raised = false
						CreateThread(function()
							guard(s, function()
								perform(s, id == -1 and "practice" or "aim", id == -1 and tok or id, tok)
							end)
						end)
					end
				elseif s.raised then
					dropCam(s)
					s.raised = false
					s.target = nil
					s.token = nil
					s.hit = nil
					s.lockAt = nil
					s.sampleAt = nil
					s.aim = false
					s.busy = false
					pose(s, read)
					panel(s, true)
				end
			elseif s.card then
				local start = point(o, 0, 0.082, 0.052)
				local dest = GetEntityCoords(s.card)
				DrawLine(start.x, start.y, start.z, dest.x, dest.y, dest.z, 220, 45, 28, 175)
			end
			Wait(0)
		end
	end)
end
if WalletCredentialDesk.enabled and WalletCredentialDesk.command then RegisterCommand(WalletCredentialDesk.command, function()
	open(false)
end, false) end
if WalletCredentialDesk.enabled and WalletCredentialDesk.practiceCommand then RegisterCommand(WalletCredentialDesk.practiceCommand, function()
	if session then
		local was = session.clone
		close(session)
		if was then
			return
		end
	end
	CreateThread(function()
		open(true)
	end)
end, false) end
RegisterCommand("olu_reader_stow", function()
	if session then
		close(session)
	end
end, false)
RegisterKeyMapping("olu_reader_stow", WalletL("reader_stow"), "keyboard", "BACK")
exports("useReader", function(data)
	if not WalletCredentialDesk.enabled or not WalletCredentialDesk.useItem then return end
	if WalletProviders.inventory then
		WalletClientItems:useItem(data, function(ok)
			if ok then
				CreateThread(function() open(false,"item") end)
			end
		end)
	end
end)
RegisterNUICallback("readerAction", function(b, cb)
	local s = session
	cb(true)
	if not s or not s.focus then
		return
	end
	if b.op == "exit" then
		return close(s)
	end
	if s.busy then
		return
	end
	if b.op == "clear" then
		s.state.result = nil
		return panel(s, true)
	end
	if b.op ~= "scan" then
		return
	end
	s.busy = true
	CreateThread(function()
		guard(s, function()
			s.state.mode = b.mode
			if b.mode == "inventory" then
				perform(s, "inventory", tonumber(b.slot))
			else
				if session ~= s then
					return
				end
				s.aim = true
				panel(s, false)
			end
		end)
	end)
end)
AddEventHandler("onResourceStop", function(r)
	if r == GetCurrentResourceName() then
		close(session)
		if lcd then
			DestroyDui(lcd)
			lcd = nil
		end
	end
end)
AddEventHandler("QBCore:Client:OnPlayerUnload", function()
	close(session)
end)
RegisterNetEvent("esx:onPlayerLogout", function()
	close(session)
end)

AddEventHandler('olu_wallet:reader:pocket',function() if WalletCredentialDesk.enabled and WalletCredentialDesk.useItem then open(false,"item") end end)
