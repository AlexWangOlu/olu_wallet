WalletPortrait={};local P=WalletPortrait
local choices={auto=true,MugShotBase64=true,uz_MugShot=true,native=true}
function P.provider()
    local saved=GetResourceKvpString('portrait:provider') or GetConvar('olu_wallet:portrait','auto')
    if choices[saved] and saved~='auto' and (saved=='native' or GetResourceState(saved)=='started') then return saved end
    for _,resource in ipairs({'uz_MugShot','MugShotBase64'}) do if GetResourceState(resource)=='started' then return resource end end
    return 'native'
end
RegisterCommand('walletphoto',function()
    local options={{value='auto',label='Automatic'},{value='native',label='GTA headshot'}}
    for _,name in ipairs({'MugShotBase64','uz_MugShot'}) do if GetResourceState(name)=='started' then options[#options+1]={value=name,label=name} end end
    local v=lib.inputDialog(WalletL('portrait'),{{type='select',label=WalletL('provider'),options=options,default=(function() local k=GetResourceKvpString('portrait:provider') or GetConvar('olu_wallet:portrait','auto');for _,o in ipairs(options) do if o.value==k then return k end end;return 'auto' end)(),required=true}})
    if v and choices[v[1]] then SetResourceKvp('portrait:provider',v[1]) end
end,false)
local pending,handles={},{};local serial=0
local function small(image)
    serial=serial+1;local id=serial;local p=promise.new();pending[id]=p
    SendNUIMessage({portraitJob=id,image=image});SetTimeout(3200,function()if pending[id] then pending[id]=nil;p:resolve(false) end end);return Citizen.Await(p)
end
RegisterNUICallback('portraitReady',function(b,cb)
    local p=pending[b.id];cb(true);if p then pending[b.id]=nil;p:resolve(type(b.image)=='string' and #b.image<=48000 and b.image:match('^data:image/jpeg;base64,') and b.image or false) end
end)
function P.read(ped)
    local provider=P.provider()
    if provider~='native' then
        local p=promise.new();local finished=false
        CreateThread(function()local ok,data=pcall(function()return exports[provider]:GetMugShotBase64(ped,false) end)
            if not finished then finished=true;p:resolve(ok and data or false) end end)
        SetTimeout(3200,function()if not finished then finished=true;p:resolve(false) end end)
        local raw=Citizen.Await(p)
        if type(raw)=='string' and #raw<=1600000 then
            if raw:match('^[A-Za-z0-9+/=]+$') then raw='data:image/png;base64,'..raw end
            if raw:match('^data:image/[%a]+;base64,') then local img=small(raw);if img then return img end end
        end
    end
    local h=RegisterPedheadshot(ped);if not h or h<0 then return end;handles[h]=true
    local limit=GetGameTimer()+2000;while not IsPedheadshotReady(h) and GetGameTimer()<limit do Wait(25) end
    local photo;if IsPedheadshotValid(h) and IsPedheadshotReady(h) then local tex=GetPedheadshotTxdString(h);photo=small(('https://nui-img/%s/%s'):format(tex,tex)) end
    handles[h]=nil;UnregisterPedheadshot(h);return photo
end
AddEventHandler('onResourceStop',function(r)if r==GetCurrentResourceName() then for h in pairs(handles)do UnregisterPedheadshot(h) end end end)
