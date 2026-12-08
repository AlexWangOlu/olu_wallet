-- One catalogue for inventory identity, rendering, editor defaults and server validation.
WalletAtelier={};local A=WalletAtelier
local function read(file)return assert(json.decode(assert(LoadResourceFile(GetCurrentResourceName(),'atelier/'..file..'.json'))))end
A.styles=read('styles');A.palette=read('palette');A.items={}
local inks={blind=true,gold=true,silver=true};local fonts={serif=true,sans=true,mono=true};local art={star=true,bolt=true,bloom=true,moon=true,wave=true,peak=true,orbit=true,heart=true}
local function num(v,lo,hi)return type(v)=='number' and v>=lo and v<=hi and v%1==0 end

local stock,surfaces={},read('surfaces');A.street={}
for _,b in ipairs(read('street')) do stock[b.id]=true;A.street[#A.street+1]={id=b.id,name=b.name,group=b.group} end

-- Only bounded, decoded 48px indexed artwork can travel with inventory metadata.
local function dense(t,max)
    if type(t)~='table' then return end;local n=0
    for i in pairs(t) do if not num(i,1,max) then return end;n=n+1 end
    for i=1,n do if t[i]==nil then return end end;return n
end
local function patches(kind,layers)
    local n=dense(layers,6);if not n then return end;local out={};local images=0
    for i=1,n do local b=layers[i];if type(b)~='table' or not num(b.size,8,42) or not num(b.angle,-180,180) or dense(b.grid,108)~=108 then return end
        local allowed=false;for _,part in ipairs(surfaces[kind]) do if b.part==part then allowed=true;break end end;if not allowed then return end
        local v={id=b.id,part=b.part,grid={},size=b.size,angle=b.angle};local anchor;local visible=0
        for j=1,108,3 do local x,y,z=b.grid[j],b.grid[j+1],b.grid[j+2];if not (x==9999 and y==0 and z==0) then
            if not num(x,-2000,2000) or not num(y,-2000,2000) or not num(z,-2000,2000) then return end
            anchor=anchor or {x,y,z};if (x-anchor[1])^2+(y-anchor[2])^2+(z-anchor[3])^2>(16*b.size+100)^2 then return end;visible=visible+1
        end;v.grid[j]=x;v.grid[j+1]=y;v.grid[j+2]=z end;if visible<27 then return end
        if b.id=='bitmap' then images=images+1;local colors=dense(b.pal,15);if images>2 or not colors or colors<1 or type(b.bits)~='string' or #b.bits~=1536 or b.bits:find('[^A-Za-z0-9+/]') then return end
            v.pal={};for j,h in ipairs(b.pal)do if type(h)~='string' or #h~=6 or h:find('[^a-f0-9]') then return end;v.pal[j]=h end;v.bits=b.bits
        elseif b.id=='thread' then if type(b.label)~='string' or #b.label>96 or b.label:find('%c') or not utf8.len(b.label) or not num(utf8.len(b.label),1,24) then return end;v.label=b.label
        elseif not stock[b.id] then return end;out[i]=v
    end;return out
end
for kind,s in pairs(A.styles) do
    s.key=kind;A.items['olu_'..kind..'_wallet']=kind;s.allowed={[s.color]=true,[s.lining]=true};for _,hex in pairs(A.palette) do s.allowed[hex]=true end
end
function A.defaults(k)local s=A.styles[k];return {v=1,outer=s.color,inner=s.lining,text='',font='serif',ink='blind',x=50,y=72,size=10,stickers={}} end
function A.validate(k,v)
    local s=A.styles[k];if not s or type(v)~='table' or not s.allowed[v.outer] or not s.allowed[v.inner] or not inks[v.ink] or not fonts[v.font] then return end
    if type(v.text)~='string' or #v.text>96 or v.text:find('%c') or not (utf8.len(v.text) and utf8.len(v.text)<=24) then return end
    if not num(v.x,8,92) or not num(v.y,8,92) or not num(v.size,5,18) or type(v.stickers)~='table' then return end
    local out={v=1,outer=v.outer,inner=v.inner,text=v.text,font=v.font,ink=v.ink,x=v.x,y=v.y,size=v.size,stickers={}}

    local count=0;for i,b in pairs(v.stickers) do
        if not num(i,1,6) or type(b)~='table' or not art[b.id] or not num(b.x,8,92) or not num(b.y,8,92) or not num(b.size,8,32) or not num(b.angle,-180,180) then return end
        out.stickers[i]={id=b.id,x=b.x,y=b.y,size=b.size,angle=b.angle};count=count+1
    end
    for i=1,count do if not out.stickers[i] then return end end
    if v.layers~=nil then local layers=patches(k,v.layers);if not layers then return end;if #layers>0 then out.layers=layers end end
    return out
end
