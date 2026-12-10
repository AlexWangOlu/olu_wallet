local S,C=StudioRegistry,WalletStudio
local db=S.db
local function no(msg)return {ok=false,error=msg} end
local function position(src)
    local ped=GetPlayerPed(src);if ped==0 or GetPlayerRoutingBucket(src)~=0 then return end
    local c=GetEntityCoords(ped);return {x=c.x,y=c.y,z=c.z,h=GetEntityHeading(ped)}
end
local function validName(n)return type(n)=='string' and #n<=96 and not n:find('%c') and n:match('%S') end
local function station(src,a,actor)
    local id=a.station;local shop=id=='boutique';local old=shop and db.shop or (type(id)=='string' and db.stations[id]);local op=a.op
    if shop and (op=='delete' or op=='create') then return no(WalletL('the_permanent_boutique_can_be_paused_it_cannot_be_added_or_d')) end
    if op~='create' and not old then return no(WalletL('office_not_found_refresh_the_list')) end
    if op=='create' then
        if #S.locations(false)>=C.maxStations then return no(WalletL('office_limit_reached')) end
        if not validName(a.name) then return no(WalletL('enter_a_valid_office_name')) end
        local coords=position(src);if not coords then return no(WalletL('choose_a_public_location')) end
        db.sequence=db.sequence+1;id='S'..db.sequence;old={id=id,role=a.role=='press' and 'press' or 'office',name=a.name,pos=coords,active=true,blip=WalletMap.defaults(false)};db.stations[id]=old
    elseif op=='rename' then
        if not validName(a.name) then return no(WalletL('enter_a_valid_office_name')) end;old.name=a.name
    elseif op=='move' then
        local coords=position(src);if not coords then return no(WalletL('choose_a_public_location')) end;old.pos=coords
    elseif op=='configure' then
        if not validName(a.name) then return no(WalletL('enter_a_valid_location_name')) end
        local b=a.blip;local function within(n,lo,hi,integer)return type(n)=='number' and n>=lo and n<=hi and (not integer or n%1==0) end
        if type(b)~='table' or type(b.enabled)~='boolean' or type(b.shortRange)~='boolean' or not within(b.sprite,1,999,true) or not within(b.colour,0,85,true) or not within(b.scale,.2,2) or (b.label~='' and not validName(b.label)) then return no(WalletL('invalid_blip_settings')) end
        local p=a.pos
        if p~=nil and (type(p)~='table' or not within(p.x,-16000,16000) or not within(p.y,-16000,16000) or not within(p.z,-1000,3000) or not within(p.h,0,360)) then return no(WalletL('enter_valid_coordinates_and_heading')) end
        old.blip={enabled=b.enabled,shortRange=b.shortRange,sprite=b.sprite,colour=b.colour,scale=b.scale,label=b.label};old.name=a.name
        if p then old.pos={x=p.x,y=p.y,z=p.z,h=p.h%360} end
    elseif op=='toggle' then old.active=not old.active
    elseif op=='delete' then db.stations[id]=nil
    else return no(WalletL('unsupported_action')) end
    S.log(actor,({configure=WalletL('update_location'),create=WalletL('add_office'),rename=WalletL('rename'),move=WalletL('relocate'),toggle=old.active and WalletL('enable') or WalletL('pause'),delete=WalletL('remove_office')})[op],old.name)
    if shop then TriggerClientEvent('olu_wallet:boutique:site',-1,db.shop)
    else TriggerClientEvent('olu_wallet:studio:locations',-1,S.locations(true)) end
    return S.snapshot()
end
local busy=false
lib.callback.register('olu_wallet:studio:admin',function(src,a)
    if not IsPlayerAceAllowed(src,C.permission) then return no(WalletL('document_administration_access_required')) end
    if type(a)~='table' then return no(WalletL('invalid_request')) end
    if a.op=='read' then return S.snapshot() end
    if busy or a.revision~=db.revision then return no(WalletL('record_updated_refresh_and_try_again')) end
    local p=WalletIdentity(src);if not p then return no(WalletL('load_your_character_first')) end
    busy=true
    local ok,result=xpcall(function()
        if a.op == 'pressPrices' then
            local prices = a.prices
            if type(prices) ~= 'table' then return no(WalletL('press_invalid_prices')) end
            local normalized = {}
            for i = 1, 3 do
                local price = prices[i]
                if type(price) ~= 'number' or price % 1 ~= 0 or price <= (normalized[i-1] or 0)
                    or price > 2147483647 then return no(WalletL('press_invalid_prices')) end
                normalized[i] = math.tointeger(price)
            end
            db.pressPrices = normalized
            S.log(S.name(p), WalletL('press_prices'), table.concat(normalized, ' / '))
            return S.snapshot()
        end
        if a.op=='issue' then
            if type(a.target)~='number' or not math.tointeger(a.target) then return no(WalletL('select_a_holder')) end
            local r=S.issue(a,S.name(p));if not r.ok then return r end
            TriggerClientEvent('olu_wallet:notice',a.target,{type='success',description=WalletL('collected')..C.kinds[a.kind].label})
            return S.snapshot()
        end
        return station(src,a,S.name(p)) end,debug.traceback)
    busy=false;if not ok then print('[walletstudio] '..result);return no(WalletL('action_incomplete_refresh_the_records')) end
    return result
end)
lib.callback.register('olu_wallet:boutique:site',function()return db.shop end)
lib.callback.register('olu_wallet:studio:locations',function()return S.locations(true) end)
