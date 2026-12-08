-- Map handles live independently of streamed peds (including at long distances).
local M=WalletMap
function M.remove(handle)if handle and DoesBlipExist(handle) then RemoveBlip(handle) end end
function M.apply(handle,site)
    local b=site and site.blip
    if not site or not site.active or not b or not b.enabled then M.remove(handle);return nil end
    local p=site.pos
    if not handle or not DoesBlipExist(handle) then handle=AddBlipForCoord(p.x,p.y,p.z) else SetBlipCoords(handle,p.x,p.y,p.z) end
    SetBlipSprite(handle,b.sprite);SetBlipColour(handle,b.colour);SetBlipScale(handle,b.scale+0.0);SetBlipAsShortRange(handle,b.shortRange)
    BeginTextCommandSetBlipName('STRING');AddTextComponentSubstringPlayerName(b.label~='' and b.label or site.name);EndTextCommandSetBlipName(handle)
    return handle
end
