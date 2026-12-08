-- Optional, server-side adapter. The stock BL release does not expose the wallet address contract.
WalletInspect={}
function WalletInspect.open(src,name,address)
    local item=exports.olu_wallet:resolveForInspect(src,address)
    if not item or item.name~=name then return false end
    if GetConvar('olu_wallet:inspect','builtin')=='bl' and GetResourceState('bl_idcard')=='started' then
        local ok,accepted=pcall(function()return exports.bl_idcard:inspectItem(src,name,address) end)
        if ok then return accepted==true end -- do not override an explicit busy/denied result
    end
    WalletPresentation.read(src,address)
    local m=item.metadata
    TriggerClientEvent('olu_wallet:inspect:read',src,m.record,m.subject==src)
    return true
end
