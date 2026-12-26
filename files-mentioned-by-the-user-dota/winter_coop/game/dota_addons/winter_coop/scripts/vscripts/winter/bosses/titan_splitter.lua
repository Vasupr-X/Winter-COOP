local S={}
local function now() return GameRules:GetGameTime() end
local function live(h) return h and not h:IsNull() and h:IsAlive() end
local function ground(p) return GetGroundPosition(p,nil) end
function S.build(c,origin,center,pattern)
 local lines={}
 local function segment(p,q,delay)
  local a,b=ground(p),ground(q)
  local delta=Vector(b.x-a.x,b.y-a.y,0)
  local len=delta:Length2D()
  if len<1e-3 then return end
  lines[#lines+1]={a=a,b=b,dir=delta*(1/len),len=len,delay=delay}
 end
 local length=c.splitterLength
 if pattern=="cross_split" then
  for _,dir in ipairs({Vector(1,0,0),Vector(-1,0,0),Vector(0,1,0),Vector(0,-1,0)}) do
   segment(origin,origin+dir*length,0)
  end
 elseif pattern=="single_line" then
  -- Legacy scheduler ID, four north-to-south lanes.
  for i=1,4 do
   local p=center+Vector((i-2.5)*c.laneSpacing,c.north,0)
   for offset=0,2*c.north-1,length do
    segment(p-Vector(0,offset,0),p-Vector(0,math.min(2*c.north,offset+length),0),offset/c.splitSpeed)
   end
  end
 elseif pattern=="radial_fissure" then
  if length>0 then
   for layer,r in ipairs(c.squareRadii) do
    local start=(layer-1)*c.layerGap
    local p=center+Vector(-r,r,0)
    local side=2*r
    for _,dir in ipairs({Vector(1,0,0),Vector(0,-1,0),Vector(-1,0,0),Vector(0,1,0)}) do
     local offset=0
     while offset<side-1e-3 do
      local chunkLen=math.min(length,side-offset)
      segment(p+dir*offset,p+dir*(offset+chunkLen),start)
      start=start+chunkLen/c.splitSpeed
      offset=offset+chunkLen
     end
     p=p+dir*side
    end
   end
  end
 end
 return lines
end
function S.closest(l,p)
 local d=p-l.a
 local k=math.max(0,math.min(l.len,d.x*l.dir.x+d.y*l.dir.y))
 return ground(l.a+l.dir*k)
end
function S.launch(st,pattern)
 local b=st.boss
 local lines=S.build(st.cfg,b:GetAbsOrigin(),st.center,pattern)
 if #lines==0 then return false end
 st.castLockUntil=now()+st.cfg.castPoint
 st.split={lines=lines,at=st.castLockUntil,hits={}}
 b.wcBusy=true
 b:Stop()
 b:AddNewModifier(b,nil,"modifier_wc_et_cast_lock",{})
 b:SetForwardVector(lines[1].dir)
 b:StartGesture(ACT_DOTA_CAST_ABILITY_5)
 b:EmitSound(st.fx.soundSplitter)
 return true
end
local function retire(st,l,abort)
 if l.id then st.manager.objects:removeHazard(l.id,"split_end") l.id=nil end
 if l.fx then
  if abort then
   ParticleManager:DestroyParticle(l.fx,true)
  end
  ParticleManager:ReleaseParticleIndex(l.fx)
  l.fx=nil
 end
end
function S.clear(st)
 if not st.split then return end
 for _,l in ipairs(st.split.lines) do retire(st,l,true) end
 local busyElsewhere=st.restorative~=nil or now()<(st.castLockUntil or 0)
 if st.boss and not st.boss:IsNull() then
  st.boss:StopSound("Hero_ElderTitan.EarthSplitter.Projectile")
  if not busyElsewhere then
   st.boss:RemoveModifierByName("modifier_wc_et_cast_lock")
   st.boss.wcBusy=nil
  end
 end
 st.split=nil
end
function S.tick(st)
 local s=st.split
 local c=st.cfg
 local pending=false
 local sound=false
 for _,l in ipairs(s.lines) do
  local dt=now()-s.at-l.delay
  if not l.done then
   if dt>=0 and not l.id then
    l.id=DoUniqueString("et_split")
    st.manager.objects:registerHazard({id=l.id,kind="et_earth_splitter",shape="line",pos=l.a,endPos=l.b,
     radius=c.splitterWidth/2,width=c.splitterWidth,telegraph=true,severity=3,expiresAt=s.at+l.delay+c.splitterWindup})
    if not s.started then
     st.boss:EmitSound("Hero_ElderTitan.EarthSplitter.Projectile")
     if not st.restorative and now()>=(st.castLockUntil or 0) then
      st.boss:RemoveModifierByName("modifier_wc_et_cast_lock")
      st.boss.wcBusy=nil
     end
     s.started=true
    end
    l.fx=st.effects.crack(l.a,c.splitterWindup)
   end
   if l.fx then ParticleManager:SetParticleControl(l.fx,1,ground(l.a+l.dir*math.min(l.len,dt*c.splitSpeed))) end
   if dt>=c.splitterWindup then
    sound=true
    l.done=true
    retire(st,l,false)
    for _,h in pairs(st.team) do
     if live(h) and not s.hits[h] and not (h.IsOutOfGame and h:IsOutOfGame()) and not (h.IsInvulnerable and h:IsInvulnerable()) then
      local p=h:GetAbsOrigin()
      local q=S.closest(l,p)
      if (p-q):Length2D()<=c.splitterWidth*.5 then
       s.hits[h]=true
       if h.Interrupt then h:Interrupt() end
       for _,kind in ipairs({DAMAGE_TYPE_PHYSICAL,DAMAGE_TYPE_MAGICAL}) do
        if live(h) then st.damage({victim=h,attacker=st.boss,damage=c.splitterDamage*.5,damage_type=kind}) end
       end
       if live(h) then
        local slow=h:AddNewModifier(st.boss,nil,"modifier_wc_et_slow",{duration=c.slowDuration})
        if slow then slow:SetStackCount(c.slow) end
        local safeFloor=(not st.floor or not st.floor.support or st.floor.support(st,q))
        local falling=h.HasModifier and h:HasModifier("modifier_wc_et_fall")
        if safeFloor and not falling and GridNav:IsTraversable(q) and not GridNav:IsBlocked(q) then
         h:AddNewModifier(st.boss,nil,"modifier_wc_et_splitter_pull",{
          duration=c.splitterPullDuration or 0.22,
          tx=q.x,ty=q.y,tz=q.z,
         })
        end
       end
      end
     end
    end
   else pending=true end
  end
 end
 if sound then st.boss:EmitSound(st.fx.soundDestroy) end
 if not pending then S.clear(st) end
end
return S
