-- Right-handed basis; FiveM Get/SetEntityMatrix order is forward, right, up, position.
WalletPose = {}
local P = WalletPose
function P.unit(v,fallback) local n=#v; if n<0.00001 then return fallback end; return v/n end
function P.cross(a,b) return vector3(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x) end
function P.ease(t) t=math.max(0,math.min(1,t));return t*t*(3-2*t) end
function P.lerp(a,b,t) return a+(b-a)*t end
function P.frame(entity)
    local y,x,z,p=GetEntityMatrix(entity);return {x=x,y=y,z=z,p=p}
end
function P.point(a,v) return a.p+a.x*v.x+a.y*v.y+a.z*v.z end
function P.face(pin,eye,base)
    local z=P.unit(eye-pin,base.z);local x=P.unit(P.cross(vector3(0,0,1),z),base.x)
    return {x=x,y=P.unit(P.cross(z,x),base.y),z=z,p=pin}
end
local function quat(a)
    local x,y,z=a.x,a.y,a.z;local tr=x.x+y.y+z.z
    if tr>0 then local s=math.sqrt(tr+1)*2;return {(y.z-z.y)/s,(z.x-x.z)/s,(x.y-y.x)/s,s/4}
    elseif x.x>y.y and x.x>z.z then local s=math.sqrt(1+x.x-y.y-z.z)*2;return {s/4,(y.x+x.y)/s,(z.x+x.z)/s,(y.z-z.y)/s}
    elseif y.y>z.z then local s=math.sqrt(1+y.y-x.x-z.z)*2;return {(y.x+x.y)/s,s/4,(z.y+y.z)/s,(z.x-x.z)/s}
    else local s=math.sqrt(1+z.z-x.x-y.y)*2;return {(z.x+x.z)/s,(z.y+y.z)/s,s/4,(x.y-y.x)/s} end
end
function P.blend(a,b,t)
    local u,v=quat(a),quat(b);local dot=0;for i=1,4 do dot=dot+u[i]*v[i] end
    if dot<0 then dot=-dot;for i=1,4 do v[i]=-v[i] end end
    local l,r=1-t,t
    if dot<.9995 then local ang=math.acos(dot);local s=math.sin(ang);l=math.sin(l*ang)/s;r=math.sin(r*ang)/s end
    local q={};local n=0;for i=1,4 do q[i]=l*u[i]+r*v[i];n=n+q[i]^2 end;n=math.sqrt(n)
    local x,y,z,w=q[1]/n,q[2]/n,q[3]/n,q[4]/n
    return {x=vector3(1-2*(y*y+z*z),2*(x*y+w*z),2*(x*z-w*y)),y=vector3(2*(x*y-w*z),1-2*(x*x+z*z),2*(y*z+w*x)),z=vector3(2*(x*z+w*y),2*(y*z-w*x),1-2*(x*x+y*y)),p=P.lerp(a.p,b.p,t)}
end
function P.place(e,a)
    SetEntityMatrix(e,a.y.x,a.y.y,a.y.z,a.x.x,a.x.y,a.x.z,a.z.x,a.z.y,a.z.z,a.p.x,a.p.y,a.p.z)
end

-- Compare against the last submitted frame (never the last sampled one), so even
-- sub-threshold motion accumulates. No cap on input polling or moving poses.
function P.sameFrame(a,b)
    return a and #(a.p-b.p)<.00012 and #(a.x-b.x)<.0008 and #(a.y-b.y)<.0008 and #(a.z-b.z)<.0008
end
