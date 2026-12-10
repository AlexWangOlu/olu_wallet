local A=WalletAtelier;local editor;local serial=0
function A.editing()return editor~=nil end
local function exit(s)
    if not s or editor~=s then return end;editor=nil;WalletHints.show('atelier',nil)
    if s.focus then SetNuiFocus(false,false) end;SendNUIMessage({atelier='close'})
end
local function enter(slot,fromShop)
    if editor or exports.olu_wallet:isViewingWallet() or (not fromShop and not IsGameplayCamRendering()) then
        lib.notify({description=WalletL('leave_the_current_camera_or_menu_then_enter_the_atelier'),type='error'});return false
    end
    if LocalPlayer.state.invOpen then WalletClientItems:closeInventory() end
    serial=serial+1;local s={serial=serial,ped=PlayerPedId(),ends=GetGameTimer()+240000};editor=s
    local ok,err=xpcall(function()
        -- The shop camera and NUI may still own the render pass after release.
        local deadline=GetGameTimer()+(fromShop and 2200 or 750)
        while editor==s and (LocalPlayer.state.invOpen or IsNuiFocused() or not IsGameplayCamRendering()) and GetGameTimer()<deadline do Wait(0) end
        if editor~=s then return end
        if LocalPlayer.state.invOpen or IsNuiFocused() or not IsGameplayCamRendering() then
            lib.notify({description=WalletL('another_camera_or_menu_is_active_close_it_and_try_again'),type='error'});return exit(s)
        end
        if not slot then
            local opts={};for i,it in pairs(WalletClientItems:GetPlayerItems() or {}) do local kind=A.items[it.name];if kind then opts[#opts+1]={value=tostring(it.slot or i),label=A.styles[kind].label..' · #'..(it.slot or i)} end end
            table.sort(opts,function(a,b)return tonumber(a.value)<tonumber(b.value) end)
            if #opts==0 then lib.notify({description=WalletL('no_wallets_in_your_inventory')});return exit(s) end
            if #opts==1 then slot=tonumber(opts[1].value) else local r=lib.inputDialog(WalletL('choose_a_wallet_to_customize'),{{type='select',label=WalletL('wallet'),options=opts,required=true}});slot=r and tonumber(r[1]) end
        end
        if not slot or editor~=s then return exit(s) end
        local w=lib.callback.await('olu_wallet:open',false,slot);if editor~=s then return end
        if not w or not A.items[w.name] then lib.notify({description=WalletL('the_wallet_has_moved_select_it_again')});return exit(s) end
        s.token=w.token;s.slot=slot;s.id=w.id;s.kind=A.items[w.name];local k=A.items[w.name];s.focus=true;SetNuiFocus(true,true)
        SendNUIMessage({atelier='edit',lang=GetConvar('olu_wallet:locale','en'),session=s.serial,kind=k,style=A.styles[k],palette=A.palette,street=A.street,finish=A.validate(k,w.finish) or A.defaults(k)})
        local readyBy=GetGameTimer()+3000
        while editor==s and s.ready==nil and GetGameTimer()<readyBy do Wait(0) end
        if editor==s and not s.ready then
            lib.notify({description=WalletL('the_editor_could_not_open_speak_to_the_clerk_again'),type='error'});exit(s)
        end
    end,debug.traceback);if not ok then exit(s);print('[wallet atelier] '..err);lib.notify({description=WalletL('the_atelier_did_not_load_speak_to_the_clerk_again'),type='error'}) end
    return ok and editor==s and s.focus==true
end
RegisterCommand('walletatelier',function()CreateThread(function() enter() end)end,false)
function A.enterFromShop(slot)return enter(slot,true) end
local editorSteps={
    loaded={'custom','exitUI'}, orbit={'custom','rotateUI zoomUI exitUI'},
    stickers={'stickers','spinUI zoomUI exitUI'}, place={'stickers','placeUI spinUI zoomUI cancelUI'},
    layer={'stickers','moveUI spinUI zoomUI exitUI'}, selected={'stickers','moveUI snapUI spinUI zoomUI exitUI'},
    lettering={'lettering','letterUI exitUI'}, empty={'lettering','writeUI exitUI'}
}
RegisterNUICallback('atelierHints',function(b,cb)
    if type(b)=='table' and type(b.revision)=='number' and editor and editor.serial==b.session and (not editor.hintRevision or b.revision>editor.hintRevision) then
        editor.hintRevision=b.revision
        local hint=editorSteps[b.step]
        WalletHints.show('atelier',hint and hint[1],hint and hint[2])
    end
    cb(true)
end)
RegisterNUICallback('atelierReady',function(b,cb)
    if editor and editor.serial==b.session then editor.ready=b.ok==true end;cb(true)
end)
RegisterNUICallback('atelierCancel',function(_,cb)exit(editor);cb(true)end)
RegisterNUICallback('atelierSave',function(body,cb)
    local s=editor;if not s or not s.focus or s.saving then return cb({ok=false}) end
    s.saving=true;local ran,ok,why=pcall(lib.callback.await,'olu_wallet:act',false,s.token,'finish',body.finish);local show=editor==s and ran and ok and body.show==true;exit(s)
    if show then TriggerEvent('olu_wallet:atelier:cover',s.kind,s.slot,s.id) end
    lib.notify({description=ran and ok and WalletL('wallet_customization_saved') or (ran and why or WalletL('could_not_save_please_reopen_the_editor')),type=ran and ok and 'success' or 'error'});cb({ok=ran and ok==true})
end)
CreateThread(function()while true do Wait(350);local s=editor;if s and (s.ped~=PlayerPedId() or IsEntityDead(s.ped) or IsPauseMenuActive() or GetGameTimer()>s.ends or (s.focus and (LocalPlayer.state.invOpen or not IsGameplayCamRendering()))) then exit(s) end end end)
AddEventHandler('onResourceStop',function(r)if r==GetCurrentResourceName() then exit(editor) end end)
AddEventHandler('olu_wallet:studio:reset',function()exit(editor)end);AddEventHandler('QBCore:Client:OnPlayerUnload',function()exit(editor)end);RegisterNetEvent('esx:onPlayerLogout',function()exit(editor)end)
