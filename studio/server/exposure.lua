-- ServerCapture uploads directly to this FXServer over HTTP, not over the game event channel.
-- Bound every async wait. Never fall back to screencapture's latent NUI transport.
WalletExposure={}
local function awaitResult(start,ms)
    local p=promise.new();local finished=false
    local function done(value) if not finished then finished=true;p:resolve(value or false) end end
    SetTimeout(ms,function()done(false)end);start(done);return Citizen.Await(p)
end
function WalletExposure.print(src,stillHere)
    if GetResourceState('screencapture')~='started' or GetResourceMetadata('screencapture','protocol',0)~='http' then return nil,WalletL('photography_requires_the_local_http_upload') end
    local raw=awaitResult(function(done)
        exports.screencapture:serverCapture(src,{encoding='png',maxWidth=1280,maxHeight=720},done,'base64')
    end,11000)
    if not stillHere() then return end
    if type(raw)~='string' or #raw>5500000 or not raw:match('^data:image/png;base64,') then return nil,WalletL('no_exposure_received_check_the_capture_service_or_retake') end
    -- Keep the neutral grey studio background. Do not key out a player's magenta hair or clothing.
    local processed=awaitResult(function(done)
        exports.uz_MugShot:ProcessImage(raw,{outputWidth=512,outputHeight=512,maxWidth=1280,maxHeight=720,maxPixels=921600,maxBase64Length=5500000,threshold=-1,feather=0,matteSoftenRadius=0,edgeResidual=0},function(err,data) done(not err and data) end)
    end,4000)
    if type(processed)~='string' or not stillHere() then return end
    return exports[GetCurrentResourceName()]:studioPrint('data:image/png;base64,'..processed)
end
