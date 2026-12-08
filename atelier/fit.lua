-- Transform geometry, sockets, exposed hit bands and hinge centres in the same coordinate system.
local function copy(v)if type(v)~='table' then return v end;local t={};for k,x in pairs(v)do t[k]=copy(x)end;return t end
local originals=copy(WalletCollection)
for key,style in pairs(WalletAtelier.styles) do
    local b=style.base;local x,y=table.unpack(style.scale);local d=copy(originals[b]);WalletCollection[key]=d
    d.baseX=d.baseX*x;d.focus=d.focus*x;d.trifold=(b=='fern');d.printPrefix=(key==b and 'ow4_'..b:sub(1,1)..'_' or 'at_'..key..'_')
    for part in pairs(d.models)do if key~=b or part=='right' then d.models[part]='ow5_'..key..'_'..part end end
    for _,h in ipairs(d.hinges)do for _,f in ipairs({'anchor','step','tail'})do h[f]=h[f]*x end end
    for _,s in ipairs(d.slots)do
        s.model=d.models['card'..s.model:match('(%d+)$')];s.at[1]=s.at[1]*x;s.at[2]=s.at[2]*y
        for _,f in ipairs({'dx','x0','x1'})do s[f]=(s[f]+.027)*x-.027 end
        for _,f in ipairs({'dy','y0','y1'})do s[f]=(s[f]+.018)*y-.018 end;s.travel=s.travel*y
    end
end
