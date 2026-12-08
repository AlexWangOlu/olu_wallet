-- Created drops are already public. If a later creation fails, refund only the
-- undistributed suffix; never remove a pile that another player may have opened.
WalletScatter = {}
function WalletScatter.place(amount, emit)
    local piles = math.min(5, amount)
    local each, remainder = amount // piles, amount % piles
    local paid = 0
    for i = 1, piles do
        local share = each + (i <= remainder and 1 or 0)
        local angle = piles == 1 and 0 or -48 + (i-1)*96/(piles-1)
        local ok, id = pcall(emit, share, angle, 1.35 + (i%2)*.55)
        if not ok or not id then break end
        paid = paid + share
    end
    return paid
end
