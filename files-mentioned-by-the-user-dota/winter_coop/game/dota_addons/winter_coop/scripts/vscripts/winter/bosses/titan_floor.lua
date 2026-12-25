-- Support is owned by the encounter, not by Dota's baked walk mesh.
local F={}
local function now() return GameRules:GetGameTime() end
local function live(u) return u and not u:IsNull() and u:IsAlive() end
local function ground(p) return GetGroundPosition(Vector(p.x,p.y,256),nil) end
local function prop(path,p,scale)
 local u=SpawnEntityFromTableSynchronous("prop_dynamic",{model=path,origin=p,solid=0,modelscale=scale})
 assert(u and not u:IsNull(),"ET failed to spawn "..path)
 if u.SetModelScale then u:SetModelScale(scale) end
 return u
end
local function move(u,p)
 if u and not u:IsNull() then u:SetAbsOrigin(p) end
end
local function tint(t,r,g,b)
 for _,part in ipairs(t.parts or {}) do
  if part.slab and not part.slab:IsNull() and part.slab.SetRenderColor then
   part.slab:SetRenderColor(r,g,b)
  end
 end
end
function F.isDestructible(t)
 return t~=nil and t.destructible~=false
end
local function countWarners(t)
 local n=0
 for _ in pairs(t.warners or {}) do n=n+1 end
 return n
end
function F.setWarning(t,active,warnerId)
 if not t then return false end
 t.warners=t.warners or {}
 local key=warnerId or "_default"
 if active then
  if t.collapsed or not F.isDestructible(t) then return false end
  t.warners[key]=true
  t.warnCount=countWarners(t)
  t.state="warning"
  tint(t,255,136,68)
  return true
 end
 t.warners[key]=nil
 t.warnCount=countWarners(t)
 if t.warnCount==0 then
  tint(t,255,255,255)
  if not t.collapsed then t.state="solid" end
 end
 return true
end
function F.tilesInArea(st,pos,radius)
 local out={}
 local r2=radius*radius
 for _,t in pairs(st.tiles or {}) do
  if F.isDestructible(t) then
   local dx=pos.x-t.center.x
   local dy=pos.y-t.center.y
   if dx*dx+dy*dy<=r2 then out[#out+1]=t end
  end
 end
 table.sort(out,function(a,b) return tostring(a.id)<tostring(b.id) end)
 return out
end
function F.getDestructionStats(st)
 local total,destroyed=0,0
 for _,t in pairs((st and st.tiles) or {}) do
  if F.isDestructible(t) then
   total=total+1
   if t.collapsed then destroyed=destroyed+1 end
  end
 end
 local ratio=total>0 and (destroyed/total) or 0
 local threshold=(st and st.cfg and st.cfg.restorativeThreshold) or 0.5
 local exceeds
 if math.abs(threshold-0.5)<1e-9 then
  exceeds=total>0 and (destroyed*2>total)
 else
  exceeds=total>0 and (ratio>threshold+1e-9)
 end
 return {
  destroyed=destroyed,
  total=total,
  ratio=ratio,
  threshold=threshold,
  exceedsThreshold=exceeds,
 }
end
function F.mount(t,c)
 local p=ground(t.center)
 t.center=p
 t.parts={}
 t.warners={}
 t.warnCount=0
 -- Subdivide only near a change in elevation. Sample each piece independently.
 local n=1
 for x=-1,1 do for y=-1,1 do
  if math.abs(ground(p+Vector(x*(t.halfSize-1),y*(t.halfSize-1),0)).z-p.z)>8 then n=4 end
 end end
 for i=1,n do for j=1,n do
  local q=ground(p+Vector((i-.5-n/2)*c.tileSize/n,(j-.5-n/2)*c.tileSize/n,0))
  local part={base=q+Vector(0,0,6),scale=c.tileSize/(480*n)}
  table.insert(t.parts,part)
  part.slab=prop(c.slab,part.base,part.scale)
 end end
end
function F.support(st,p)
 local c=st.cfg
 if p.z-ground(p).z>140 then return true end
 local hit
 for _,t in pairs(st.tiles) do
  local dx,dy=math.abs(p.x-t.center.x),math.abs(p.y-t.center.y)
  local a,b=math.max(0,dx-t.halfSize),math.max(0,dy-t.halfSize)
  if not t.collapsed and a*a+b*b<=c.footRadius^2 then return true end
  if t.collapsed and a+b==0 then hit=t end
 end
 local edge=(c.gridHalf+.5)*c.tileSize-c.footRadius
 if math.max(math.abs(p.x-st.center.x),math.abs(p.y-st.center.y))>=edge then return true end
 return not hit,hit
end
function F.restore(m,st,id)
 local t=st.tiles[id]
 if not t then return false end
 local wasCollapsed=t.collapsed==true
 t.warners={}
 t.warnCount=0
 for _,part in ipairs(t.parts or {}) do
  if part.slab and not part.slab:IsNull() then
   if part.slab.SetRenderColor then part.slab:SetRenderColor(255,255,255) end
   if part.slab.SetModelScale then part.slab:SetModelScale(part.scale) end
   move(part.slab,part.base)
  end
  if part.pit and not part.pit:IsNull() then UTIL_Remove(part.pit) end
  part.pit=nil
 end
 if wasCollapsed then
  m.world:setUnavailableZone(id,nil)
  m.objects:removeHazard(id,"restored")
 end
 t.collapsed=false t.state="solid" t.openAt=nil t.offset=nil
 return wasCollapsed
end
function F.restoreAll(m,st)
 local restored=0
 for id,t in pairs(st.tiles or {}) do
  if t.collapsed and F.restore(m,st,id) then
   restored=restored+1
  end
 end
 return restored
end
function F.drop(m,st,t)
 if not t or t.destructible==false or t.collapsed or (st.boss and not st.boss:IsNull() and st.boss:IsAlive() and st.inside(st.boss:GetAbsOrigin(),t)) then
  return false
 end
 t.warners={}
 t.warnCount=0
 tint(t,255,255,255)
 t.collapsed=true t.state="collapsed" t.openAt=now() t.offset=nil
 for _,part in ipairs(t.parts or {}) do
  if not part.pit or part.pit:IsNull() then
   part.pit=prop(st.cfg.pit,part.base-Vector(0,0,3),part.scale)
  end
 end
 m.world:setUnavailableZone(t.id,{pos=t.center,radius=t.halfSize,kind="chasm",halfSize=t.halfSize})
 m.objects:registerHazard({id=t.id,kind="et_chasm",shape="square",pos=t.center,
  width=t.halfSize*2,radius=t.halfSize,severity=4,telegraph=false})
 return true
end
local function refuge(st,p)
 local best,dist,fallback,fallbackDist
 for _,t in pairs(st.tiles) do
  local q=t.center
  local d=(p-q):Length2D()
  if not t.collapsed and GridNav:IsTraversable(q) and not GridNav:IsBlocked(q) then
   if t.state=="solid" and (not dist or d<dist) then
    best,dist=q,d
   elseif not fallbackDist or d<fallbackDist then
    fallback,fallbackDist=q,d
   end
  end
 end
 return best or fallback or (live(st.boss) and ground(st.boss:GetAbsOrigin()) or ground(st.center))
end
function F.tick(m,st)
 local c=st.cfg
 for _,t in pairs(st.tiles) do
  if t.collapsed then
   local age=math.max(0,now()-(t.openAt or now()))
   local amount=math.min(1,(age/c.dropTime)^2)
   if t.offset~=amount then
    for _,part in ipairs(t.parts or {}) do
     -- Pull edges apart while the slab sinks behind the dark interior.
     if part.slab and not part.slab:IsNull() then
      if part.slab.SetModelScale then part.slab:SetModelScale(part.scale*(1-.35*amount)) end
      move(part.slab,part.base-Vector(0,0,amount*amount*96))
     end
    end
    t.offset=amount
   end
  end
 end
 for id,h in pairs(m.team) do
  if live(h) then
   local p=h:GetAbsOrigin()
   local f=st.falls[h]
   if not f and not F.support(st,p) then
    f={at=now(),pos=p}
    st.falls[h]=f
    h:AddNewModifier(st.boss,nil,"modifier_wc_et_fall",{duration=c.dropTime+.15})
   end
   if f then
    local k=math.min(1,(now()-f.at)/c.dropTime)
    if k>=1 then
     h.deathPlace=refuge(st,f.pos)
     st.falls[h]=nil
     h:RemoveModifierByName("modifier_wc_et_fall")
     h:ForceKill(false) -- only Run.down spends a heart
     print("[WC][ET] fall player="..id.." safe="..tostring(h.deathPlace))
    end
   end
  elseif h and not h:IsNull() then
   if st.falls[h] or (h.deathPlace and not F.support(st,h.deathPlace)) then
    h.deathPlace=refuge(st,h:GetAbsOrigin())
   end
   st.falls[h]=nil
  end
 end
end
function F.clear(m,st)
 for id,t in pairs(st.tiles) do
  F.restore(m,st,id)
  for _,part in ipairs(t.parts or {}) do
   if part.slab and not part.slab:IsNull() then UTIL_Remove(part.slab) end
  end
  t.parts={}
 end
 for h,f in pairs(st.falls) do
  if live(h) then
   h:RemoveModifierByName("modifier_wc_et_fall")
   FindClearSpaceForUnit(h,ground(f.pos),true)
  end
 end
 st.falls={}
end
return F
