-- Only the server creates collectible money. These short-lived, local props
-- bridge the palm, the throw and the public inventory drops on nearby clients.
WalletThrow = {}
local noteModel = joaat("prop_anim_cash_note")
if not IsModelInCdimage(noteModel) then
    noteModel = joaat("prop_cash_note_01")
end
local dict, clip = "anim@arena@celeb@flat@solo@props@", "make_it_rain_b_player_b"
local objects = {}
local function remove(obj)
    if obj and objects[obj] then
        objects[obj] = nil
        if DoesEntityExist(obj) then
            DeleteEntity(obj)
        end
    end
end
function WalletThrow.prepare()
    return pcall(function()
        lib.requestModel(noteModel, 2500)
        lib.requestAnimDict(dict, 2500)
    end)
end
function WalletThrow.release()
    SetModelAsNoLongerNeeded(noteModel)
    RemoveAnimDict(dict)
end
AddEventHandler("onResourceStop", function(r)
    if r == GetCurrentResourceName() then
        for obj in pairs(objects) do
            remove(obj)
        end
    end
end)
RegisterNetEvent("olu_wallet:cash:flight", function(serverId, targets)
    if source ~= 65535 then
        return
    end
    local player = GetPlayerFromServerId(serverId)
    if player == -1 then
        return
    end
    local ped = GetPlayerPed(player)
    if ped == 0 or not DoesEntityExist(ped) then
        return
    end
    local since = GetGameTimer()
    if not WalletThrow.prepare() then
        WalletThrow.release()
        return
    end
    local props = {}
    local ok, err = xpcall(function()
        if player == PlayerId() then
            TaskPlayAnim(ped, dict, clip, 5., -4., 1750, 48, 0., false, false, false)
        end
        local bone = GetPedBoneIndex(ped, 57005)
        local point = GetPedBoneCoords(ped, 57005, 0., 0., 0.)
        for i = 1, #targets do
            local obj = CreateObjectNoOffset(noteModel, point.x, point.y, point.z, false, false, false)
            if obj ~= 0 then
                objects[obj] = true
                SetEntityCollision(obj, false, false)
                SetEntityHasGravity(obj, false)
                AttachEntityToEntity(
                    obj,
                    ped,
                    bone,
                    0.085,
                    0.018,
                    0.002 * i,
                    -12.,
                    85.,
                    (i - 1) * 5.,
                    false,
                    false,
                    false,
                    false,
                    2,
                    true
                )
                props[#props + 1] = { obj = obj, target = targets[i], launch = 490 + (i - 1) * 70 }
            end
        end
        while DoesEntityExist(ped) and not IsEntityDead(ped) and GetGameTimer() - since < 1550 do
            local elapsed = GetGameTimer() - since
            for i, p in ipairs(props) do
                if elapsed >= p.launch then
                    if not p.start then
                        p.start = GetEntityCoords(p.obj)
                        DetachEntity(p.obj, true, true)
                        FreezeEntityPosition(p.obj, true)
                    end
                    local t = math.min(1, (elapsed - p.launch) / 640)
                    local dest = p.target
                    local x = p.start.x + (dest.x - p.start.x) * t
                    local y = p.start.y + (dest.y - p.start.y) * t
                    local z = p.start.z + (dest.z - p.start.z) * t + 4 * t * (1 - t) * (0.48 + i * 0.045)
                    SetEntityCoordsNoOffset(p.obj, x, y, z, false, false, false)
                    SetEntityRotation(
                        p.obj,
                        math.sin(t * 7 + i) * 38 * (1 - t),
                        t * 190 * (1 - t),
                        i * 24 + t * 140,
                        2,
                        true
                    )
                end
            end
            Wait(0)
        end
    end, debug.traceback)
    for _, p in ipairs(props) do
        remove(p.obj)
    end
    WalletThrow.release()
    if not ok then
        print("[olu_wallet] cash effect: " .. tostring(err))
    end
end)
