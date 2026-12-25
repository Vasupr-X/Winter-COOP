-- Hammer owns the brush entities. Never enqueue them for entity cleanup.
-- The invisible nav sheet is independent of the visible, moving floor.
local F={}
local function now() return GameRules:GetGameTime() end
local function live(u) return u and not u:IsNull() and u:IsAlive() end
local function ground(p) return GetGroundPosition(Vector(p.x,p.y,256),nil) end
local cracks="particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp_cracks.vpcf"
local rubble="particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp_debris_large.vpcf"
local function valid(u) return u and not u:IsNull() end
function F.precache(ctx)
 PrecacheResource("particle",cracks,ctx)
 PrecacheResource("particle",rubble,ctx)
end
function F.isDestructible(t)
 return t~=nil and valid(t.brush) and t.destructible~=false
end
local function fx(path,t)
 local id=ParticleManager:CreateParticle(path,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(id,0,t.center+Vector(0,0,3))
 ParticleManager:SetParticleControl(id,1,Vector(t.halfSize,t.halfSize,0))
 return id
end
local function input(t,command)
 DoEntFireByInstanceHandle(t.brush,command,"",0,nil,nil)
end
function F.mount(t,c)
 local b=Entities:FindByName(nil,t.id)
 if not valid(b) then
  for _,u in ipairs(Entities:FindAllByClassname("func_brush")) do
   if u:GetName():sub(-#t.id)==t.id then b=u break end
  end
 end
 t.home=Vector(t.gx*480,t.gy*480,-168)
 t.center=t.home+Vector(0,0,40)
 if not valid(b) or (b:GetAbsOrigin()-t.home):Length2D()>1 or c.tileSize~=480 then
  print("[WC][ET] unbound Hammer brush "..t.id..", disabled floor damage")
  return false
 end
 t.brush=b
 t.warnings={}
 b:SetAbsOrigin(t.home)
 if b.SetRenderColor then b:SetRenderColor(255,255,255) end
 input(t,"Enable")
 return true
end
local function resetWarning(t)
 if t.crack then
  ParticleManager:DestroyParticle(t.crack,true)
  ParticleManager:ReleaseParticleIndex(t.crack)
  t.crack=nil
 end
 t.warnings={}
 if valid(t.brush) and t.brush.SetRenderColor then t.brush:SetRenderColor(255,255,255) end
 if not t.collapsed then t.state="solid" end
end
-- Overlapping windups share a single crack. Each source cancels its own key.
function F.warn(t,key)
 if not F.isDestructible(t) or t.collapsed then return false end
 t.warnings=t.warnings or {}
 t.warnings[key]=true
 if t.state~="warning" then
  t.state="warning"
  if t.brush.SetRenderColor then t.brush:SetRenderColor(255,136,68) end
  t.crack=fx(cracks,t)
 end
 return true
end
function F.cancel(t,key)
 if not t or not t.warnings then return end
 t.warnings[key]=nil
 if not next(t.warnings) then resetWarning(t) end
end
function F.stats(st)
 local total,open=0,0
 for _,t in pairs((st and st.tiles) or {}) do
  if F.isDestructible(t) then
   total=total+1
   if t.collapsed then open=open+1 end
  end
 end
 return {total=total,open=open,fraction=total>0 and open/total or 0}
end
function F.getDestructionStats(st)
 local s=F.stats(st)
 local threshold=(st and st.cfg and st.cfg.restorativeThreshold) or 0.50
 local exceeds
 if math.abs(threshold-0.5)<1e-9 then
  exceeds=s.total>0 and (s.open*2>s.total)
 else
  exceeds=s.total>0 and (s.fraction>threshold+1e-9)
 end
 return {
  destroyed=s.open,
  open=s.open,
  total=s.total,
  ratio=s.fraction,
  fraction=s.fraction,
  threshold=threshold,
  exceedsThreshold=exceeds,
 }
end
function F.tilesInArea(st,pos,radius)
 local out={}
 if not st or not pos or not radius then return out end
 local px,py=pos.x or 0,pos.y or 0
 for _,t in pairs(st.tiles or {}) do
  if F.isDestructible(t) then
   local dx=px-t.center.x
   local dy=py-t.center.y
   if math.sqrt(dx*dx+dy*dy)<=radius then
    out[#out+1]=t
   end
  end
 end
 table.sort(out,function(a,b) return tostring(a.id)<tostring(b.id) end)
 return out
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
-- One transaction for the whole field. No phase/age/percentage policy here.
function F.restoreAll(m,st)
 local restored=0
 for id,t in pairs(st.tiles) do
  resetWarning(t)
  if t.collapsed then
   if valid(t.brush) then
    t.brush:SetAbsOrigin(t.home)
    input(t,"Enable")
   end
   m.world:setUnavailableZone(id,nil)
   m.objects:removeHazard(id,"restored")
   restored=restored+1
  end
  t.collapsed=false t.state="solid" t.openAt=nil t.hidden=nil
 end
 return restored
end
function F.drop(m,st,t)
 if not t or st.closed or st.tiles[t.id]~=t or not F.isDestructible(t) or t.collapsed
    or not live(st.boss) or st.inside(st.boss:GetAbsOrigin(),t) then return false end
 resetWarning(t)
 t.collapsed=true t.state="collapsed" t.openAt=now()
 ParticleManager:ReleaseParticleIndex(fx(rubble,t))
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
 local time=now()
 for _,t in pairs(st.tiles) do
  if t.collapsed and not t.hidden then
   if not valid(t.brush) then
    F.restoreAll(m,st)
    print("[WC][ET] missing brush during collapse "..t.id)
    return
   end
   local k=math.min(1,(time-t.openAt)/c.dropTime)
   t.brush:SetAbsOrigin(t.home-Vector(0,0,768*k*k))
   if k>=1 then
    input(t,"Disable")
    t.hidden=true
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
 F.restoreAll(m,st)
 for h,f in pairs(st.falls) do
  if live(h) then
   h:RemoveModifierByName("modifier_wc_et_fall")
   FindClearSpaceForUnit(h,ground(f.pos),true)
  end
 end
 st.falls={}
end
return F
