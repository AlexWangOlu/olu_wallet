-- Only a server-reencoded print can be archived for the current station session.
local sessions,last,exposures={},{},{}
local function live(src,s)
    if not s or s~=sessions[src] or GetGameTimer()>s.untilMs then return end
    local p=StudioRegistry.present(src,s.station);return p and p.citizenid==s.cid and p
end
lib.callback.register('olu_wallet:studio:begin',function(src,id)
    local p=StudioRegistry.present(src,id);local now=GetGameTimer()
    if not p or exposures[src] or (last[src] and now-last[src]<1500) then return end
    last[src]=now;local token=lib.string.random('................')
    local s={token=token,station=id,cid=p.citizenid,untilMs=now+180000,seq=0};sessions[src]=s
    SetTimeout(180100,function()if sessions[src]==s then sessions[src]=nil end end)
    return token
end)
RegisterNetEvent('olu_wallet:studio:shutter',function(token,seq,mood,provider)
    local src=source;local s=sessions[src]
    if exposures[src] or not s or token~=s.token or not live(src,s) or not WalletStudio.moods[mood] or type(seq)~='number' or seq~=s.seq+1 then return end
    s.seq=seq;s.print=nil
    local function reply(print,reason)
        if sessions[src]==s then TriggerClientEvent('olu_wallet:studio:proof',src,token,seq,print and #print or false,reason) end
    end
    if s.last and GetGameTimer()-s.last<5100 then return reply(nil,WalletL('flash_recharging_try_another_shot_shortly')) end
    exposures[src]=s;s.last=GetGameTimer()
    local still=function()return live(src,s) and s.seq==seq end
    local ok,print,why=xpcall(function()
        if provider=='uz_MugShot' and GetResourceState(provider)=='started' and GetResourceState('screencapture')=='started' then
            local photo=WalletExposure.print(src,still);if photo then return photo end
        end
        if not still() then return end
        -- The client supplies only its own bounded headshot, never the record or recipient.
        local parts={};local limit=GetGameTimer()+16000
        for i=1,12 do
            local p=promise.new();local done=false
            local function complete(part,final) if not done then done=true;p:resolve({part,final}) end end
            SetTimeout(math.max(1,limit-GetGameTimer()),function() complete(nil,false) end)
            lib.callback('olu_wallet:studio:headPart',src,complete,token,seq,i)
            local result=Citizen.Await(p);local part,final=result[1],result[2]
            if not still() or GetGameTimer()>limit or type(part)~='string' or #part>4096 or (#part~=4096 and final~=true) then return end
            parts[i]=part;if final==true then return exports[GetCurrentResourceName()]:headPrint(table.concat(parts)) end
        end
    end,debug.traceback)
    if exposures[src]==s then exposures[src]=nil end
    if not live(src,s) then return end
    if not ok then Citizen.Trace("[walletstudio] UZ capture or print failed\n")
        return reply(nil,WalletL('print_service_unavailable')) end
    if type(print)~='string' or #print>70000 then return reply(nil,why or WalletL('no_photograph_received_retake_photo')) end
    s.print=print;s.offset=1;reply(print)
end)
-- Pull one 4 KiB slice per acknowledged RPC; no large event in either direction.
lib.callback.register('olu_wallet:studio:proofPart',function(src,token,seq,offset)
    local s=sessions[src];if not live(src,s) or s.token~=token or s.seq~=seq or not s.print or offset~=s.offset or offset>#s.print then return end
    local part=s.print:sub(offset,offset+4095);s.offset=offset+#part;return part
end)
lib.callback.register('olu_wallet:studio:photo',function(src,token,seq,filter)
    local s=sessions[src];local p=live(src,s)
    if not p or token~=s.token or seq~=s.seq or not s.print or not WalletStudio.filters[filter] then return false end
    sessions[src]=nil;SetResourceKvp('studio:latest:'..s.cid,s.print);SetResourceKvp('studio:filter:'..s.cid,filter)
    SetResourceKvpInt('studio:photo-at:'..s.cid,os.time());StudioRegistry.log(StudioRegistry.name(p),WalletL('portrait_archived_162'),StudioRegistry.db.stations[s.station].name);return true
end)
RegisterNetEvent('olu_wallet:studio:leave',function(token)local s=sessions[source];if s and s.token==token then sessions[source]=nil end end)
AddEventHandler('playerDropped',function() sessions[source]=nil;exposures[source]=nil;last[source]=nil end)
