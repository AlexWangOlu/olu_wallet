local B=WalletBoutique;local sessions,locks={},{};local ox,qbx=exports.ox_inventory,exports.qbx_core
local function nearby(src)
    local ped=GetPlayerPed(src);local shop=StudioRegistry.db.shop;local p=shop.pos;return shop.active and ped~=0 and GetEntityHealth(ped)>0 and GetPlayerRoutingBucket(src)==B.bucket and #(GetEntityCoords(ped)-vector3(p.x,p.y,p.z))<3.5
end
lib.callback.register('olu_wallet:boutique:enter',function(src)
    if locks[src] or not nearby(src) then return end
    local t={key=lib.string.random('................'),expires=GetGameTimer()+120000};sessions[src]=t;return t.key
end)
lib.callback.register('olu_wallet:boutique:buy',function(src,key,kind)
    local t=sessions[src];if locks[src] or not t or t.key~=key or t.expires<GetGameTimer() or not nearby(src) then return false,WalletL('speak_to_the_clerk_again') end
    local price=B.prices[kind];if not price then return false,WalletL('style_not_found') end
    sessions[src]=nil;locks[src]=true;local item='olu_'..kind..'_wallet';local charged=false
    local ok,success,msg=xpcall(function()
        if not ox:CanCarryItem(src,item,1) then return false,WalletL('inventory_full') end
        if (qbx:GetMoney(src,B.account) or 0)<price or not qbx:RemoveMoney(src,B.account,price,'wallet-boutique') then return false,WalletL('insufficient_bank_balance') end
        charged=true;if not ox:AddItem(src,item,1) then return false,WalletL('could_not_deliver_the_wallet') end
        charged=false;return true,WalletL('wallet_added_to_inventory')
    end,debug.traceback)
    if charged then local called,refunded=pcall(function()return qbx:AddMoney(src,B.account,price,'wallet-boutique-refund')end);if not called or not refunded then print(('[wallet shop] refund requires review: player %d, %s, %d'):format(src,item,price)) end end
    locks[src]=nil;if not ok then print('[wallet shop] '..tostring(success));return false,WalletL('transaction_incomplete_check_your_inventory_and_bank_account') end;return success,msg
end)
AddEventHandler('playerDropped',function()sessions[source]=nil end)
