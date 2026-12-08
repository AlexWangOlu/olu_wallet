-- Keep the authored socket as an invisible carrier; fit the stock GTA drawable in its local bounds.
WalletCash={}
function WalletCash.setup(s,spawn)
    for i,slot in ipairs(s.design.slots) do if slot.category=='cash' then
        local hash=s.cashHash;local native=spawn(hash);local low,high=GetModelDimensions(hash)
        local lo,hi=GetModelDimensions(joaat(slot.model));local extent=high-low;local size=hi-lo
        local order={'x','y','z'};table.sort(order,function(a,b)return extent[a]>extent[b] end)
        local target={x=math.max(.001,size.x-.002),y=math.max(.001,size.y-.002),z=.00045}
        s.money={index=i,native=native,mid=(low+high)*.5,center=(lo+hi)*.5,order=order,
            scale={target.x/math.max(.0001,extent[order[1]]),target.y/math.max(.0001,extent[order[2]]),target.z/math.max(.0001,extent[order[3]])}}
        SetEntityVisible(s.cards[i],false,false);return
    end end
end
function WalletCash.place(s)
    local m=s.money;if not m or (s.snapshot and s.snapshot.cash==0) then return end;local parent=WalletPose.frame(s.cards[m.index]);if WalletPose.sameFrame(m.last,parent) then return end;m.last=parent;local a={}
    local o=m.order;a[o[1]]=parent.x*m.scale[1];a[o[2]]=parent.y*m.scale[2];a[o[3]]=parent.z*m.scale[3]
    if #(WalletPose.cross(a.x,a.y)+a.z)<#(WalletPose.cross(a.x,a.y)-a.z) then a[o[2]]=a[o[2]]*(-1) end
    a.p=WalletPose.point(parent,m.center)-a.x*m.mid.x-a.y*m.mid.y-a.z*m.mid.z;WalletPose.place(m.native,a)
end
