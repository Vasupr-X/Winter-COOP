-- Hammer owns the brush entities. Never enqueue them for entity cleanup.
-- The invisible nav sheet is independent of the visible, moving floor.
local F={}
F.ASSETS={
 cracksFx="particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp_cracks.vpcf",
 rubbleFx="particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp_debris_large.vpcf",
 dustFx="particles/generic_gameplay/dust_impact.vpcf",
 dustLargeFx="particles/generic_gameplay/dust_impact_large.vpcf",
 snowKickupFx="particles/generic_gameplay/winter_effects_snow_kickup.vpcf",
 abyssMistFx="particles/creatures/aghanim/aghanim_self_frost_mist.vpcf",
}
local function now() return GameRules:GetGameTime() end
local function live(u) return u and not u:IsNull() and u:IsAlive() end
local function ground(p) return GetGroundPosition(Vector(p.x,p.y,256),nil) end
local function valid(u) return u and not u:IsNull() end
local function clamp(x,lo,hi)
 if x<lo then return lo end
 if x>hi then return hi end
 return x
end
local function dist2D(a,b)
 local dx=(a.x or 0)-(b.x or 0)
 local dy=(a.y or 0)-(b.y or 0)
 return math.sqrt(dx*dx+dy*dy)
end
local function hasParticleOwner(mgr)
 return mgr and mgr.trackParticle and mgr.releaseParticle
end
local function resolveOwner(t,mgr)
 if hasParticleOwner(mgr) then return mgr end
 if t and hasParticleOwner(t.mgr) then return t.mgr end
 return nil
end
local function setColor(t,col)
 if valid(t.brush) and t.brush.SetRenderColor and col then
  t.brush:SetRenderColor(col[1],col[2],col[3])
 end
end
local SOUND_CAST="Hero_ElderTitan.EarthSplitter.Cast"
local SOUND_DESTROY="Hero_ElderTitan.EarthSplitter.Destroy"
local function maybeShake(st,pos,amp,freq,dur,radius,time)
 if not ScreenShake then return false end
 local tNow=time or now()
 local minInt=(st and st.cfg and st.cfg.screenShakeMinInterval) or 0.12
 local last=st and st.lastShakeAt
 if last and (tNow-last)<minInt then return false end
 if st then st.lastShakeAt=tNow end
 ScreenShake(pos,amp,freq,dur,radius,0,false)
 return true
end
local function maybeSound(st,pos,snd,time)
 if not EmitSoundOnLocationWithCaster or not snd then return false end
 local tNow=time or now()
 local minInt=math.max((st and st.cfg and st.cfg.screenShakeMinInterval) or 0.12,0.15)
 local lastMap=st and st.lastFloorSoundAt
 if st and not lastMap then
  lastMap={}
  st.lastFloorSoundAt=lastMap
 end
 local last=lastMap and lastMap[snd]
 if last and (tNow-last)<minInt then return false end
 if lastMap then lastMap[snd]=tNow end
 local caster=(st and st.boss and not st.boss:IsNull()) and st.boss or nil
 EmitSoundOnLocationWithCaster(pos,snd,caster)
 return true
end
function F.precache(ctx)
 PrecacheResource("particle",F.ASSETS.cracksFx,ctx)
 PrecacheResource("particle",F.ASSETS.rubbleFx,ctx)
 PrecacheResource("particle",F.ASSETS.dustFx,ctx)
 PrecacheResource("particle",F.ASSETS.dustLargeFx,ctx)
 PrecacheResource("particle",F.ASSETS.snowKickupFx,ctx)
 PrecacheResource("particle",F.ASSETS.abyssMistFx,ctx)
end
function F.isDestructible(t)
 return t~=nil and valid(t.brush) and t.destructible~=false
end
local function spawnBurst(path,pos,cp1)
 local burstId=ParticleManager:CreateParticle(path,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(burstId,0,pos)
 if cp1 then
  ParticleManager:SetParticleControl(burstId,1,cp1)
 end
 ParticleManager:ReleaseParticleIndex(burstId)
end
local function spawnEdgeDust(t,pulseIdx)
 local z=(t.center.z or 0)+3
 if (pulseIdx or 0)%2==0 then
  local e=t.halfSize*0.78
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x+e,t.center.y,z))
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x-e,t.center.y,z))
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x,t.center.y+e,z))
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x,t.center.y-e,z))
 else
  local d=t.halfSize*0.65
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x+d,t.center.y+d,z))
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x-d,t.center.y-d,z))
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x+d,t.center.y-d,z))
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x-d,t.center.y+d,z))
 end
end
local function spawnPersistent(t,mgr,path,pos,cp1)
 local owner=resolveOwner(t,mgr)
 if owner then
  local trackedId=ParticleManager:CreateParticle(path,PATTACH_WORLDORIGIN,nil)
  ParticleManager:SetParticleControl(trackedId,0,pos)
  if cp1 then
   ParticleManager:SetParticleControl(trackedId,1,cp1)
  end
  owner:trackParticle(trackedId)
  return {id=trackedId,owner=owner}
 end
 local untrackedId=ParticleManager:CreateParticle(path,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(untrackedId,0,pos)
 if cp1 then
  ParticleManager:SetParticleControl(untrackedId,1,cp1)
 end
 return {id=untrackedId,owner=nil}
end
local function releasePersistent(entry)
 if not entry or not entry.id then return end
 if entry.owner then
  entry.owner:releaseParticle(entry.id)
 else
  local rawId=entry.id
  ParticleManager:DestroyParticle(rawId,true)
  ParticleManager:ReleaseParticleIndex(rawId)
 end
end
local function clearWarnParticles(t)
 local entries=t.warnFxEntries
 t.warnFxEntries=nil
 t.warnFx={}
 t.crack=nil
 if entries then
  for _,entry in ipairs(entries) do
   releasePersistent(entry)
  end
 end
end
local function releaseChasmFx(t)
 local entry=t.chasmFxEntry
 t.chasmFxEntry=nil
 t.chasmFx=nil
 if entry then
  releasePersistent(entry)
 end
end
local function activateWarningVisual(t,cfg,mgr)
 local c=cfg or t.cfg or {}
 t.state="warning"
 t.warnStage=1
 setColor(t,c.warnStage1Color or {215,210,205})
 if not t.warnFxEntries or #t.warnFxEntries==0 then
  local entry=spawnPersistent(t,mgr,F.ASSETS.cracksFx,t.center+Vector(0,0,3),Vector(t.halfSize,t.halfSize,0))
  t.warnFxEntries={entry}
  t.warnFx={entry.id}
  t.crack=t.warnFx[1]
 end
end
local function input(t,command)
 DoEntFireByInstanceHandle(t.brush,command,"",0,nil,nil)
end
function F.mount(t,c,mgr)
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
 t.cfg=c
 t.mgr=hasParticleOwner(mgr) and mgr or nil
 t.warnings={}
 t.warnFx={}
 t.warnFxEntries=nil
 t.crack=nil
 t.chasmFx=nil
 t.chasmFxEntry=nil
 t.warnStartedAt=nil
 t.warnStage=0
 t.warnDustPulses=0
 t.warnNextDustAt=nil
 t.warnStage3Shook=nil
 t.warnStage3Dust=nil
 t.rise=nil
 t.dropStartZ=nil
 t.hidden=nil
 b:SetAbsOrigin(t.home)
 if c and c.allowBrushTilt and b.SetAbsAngles then b:SetAbsAngles(0,0,0) end
 if b.SetRenderColor then b:SetRenderColor(255,255,255) end
 input(t,"Enable")
 return true
end
local function resetWarning(t,cfg)
 clearWarnParticles(t)
 t.warnings={}
 t.warnStartedAt=nil
 t.warnStage=0
 t.warnDustPulses=0
 t.warnNextDustAt=nil
 t.warnStage3Shook=nil
 t.warnStage3Dust=nil
 local c=cfg or t.cfg
 if not t.collapsed and not t.rise then
  if valid(t.brush) then
   if t.home then t.brush:SetAbsOrigin(t.home) end
   if c and c.allowBrushTilt and t.brush.SetAbsAngles then t.brush:SetAbsAngles(0,0,0) end
   if t.brush.SetRenderColor then t.brush:SetRenderColor(255,255,255) end
  end
  t.state="solid"
 end
end
-- Overlapping windups share a single crack. Each source cancels its own key.
function F.warn(t,key,mgr)
 if not F.isDestructible(t) or t.collapsed then return false end
 if hasParticleOwner(mgr) and not t.mgr then t.mgr=mgr end
 t.warnings=t.warnings or {}
 local wasEmpty=next(t.warnings)==nil
 t.warnings[key]=true
 if wasEmpty or t.warnStartedAt==nil then
  t.warnStartedAt=now()
  t.warnStage=1
  t.warnDustPulses=0
  t.warnNextDustAt=nil
  t.warnStage3Shook=nil
  t.warnStage3Dust=nil
 end
 if t.state=="rising" then
  return true
 end
 if t.state~="warning" then
  activateWarningVisual(t,t.cfg,mgr)
 end
 return true
end
function F.cancel(t,key,mgr)
 if not t or not t.warnings then return end
 if hasParticleOwner(mgr) and not t.mgr then t.mgr=mgr end
 t.warnings[key]=nil
 if not next(t.warnings) then resetWarning(t,t.cfg) end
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
function F.restoreAll(m,st,opts)
 local restored=0
 local animate=type(opts)=="table" and opts.animate==true
 local c=(st and st.cfg) or {}
 local time=now()
 local origin=(animate and opts.origin) or (st and st.center) or Vector(0,0,0)
 local waveSpeed=c.riseWaveSpeed or 2400
 local maxDelay=c.riseMaxDelay or 0.55
 local riseDur=c.riseDuration or 0.80
 local startOffset=c.riseStartOffset or 768
 for id,t in pairs(st.tiles) do
  local wasCollapsed=t.collapsed==true
  local preRestoreZ=valid(t.brush) and t.brush:GetAbsOrigin().z or (t.home.z-startOffset)
  releaseChasmFx(t)
  resetWarning(t,t.cfg or c)
  if wasCollapsed then
   m.world:setUnavailableZone(id,nil)
   m.objects:removeHazard(id,"restored")
   restored=restored+1
  end
  t.collapsed=false
  t.openAt=nil
  t.dropStartZ=nil
  if animate then
   if wasCollapsed then
    if valid(t.brush) then
     local delay=math.min(maxDelay,waveSpeed>0 and (dist2D(t.center,origin)/waveSpeed) or 0)
     local startZ=t.hidden and (t.home.z-startOffset) or preRestoreZ
     t.state="rising"
     t.rise={
      startAt=time+delay,
      duration=riseDur,
      startZ=startZ,
      started=false,
     }
    else
     t.rise=nil
     t.hidden=nil
     t.state="solid"
    end
   end
  else
   t.rise=nil
   t.hidden=nil
   if valid(t.brush) then
    t.brush:SetAbsOrigin(t.home)
    if (t.cfg or c).allowBrushTilt and t.brush.SetAbsAngles then t.brush:SetAbsAngles(0,0,0) end
    if t.brush.SetRenderColor then t.brush:SetRenderColor(255,255,255) end
    input(t,"Enable")
   end
   t.state="solid"
  end
 end
 return restored
end
function F.drop(m,st,t)
 if not t or st.closed or st.tiles[t.id]~=t or not F.isDestructible(t) or t.collapsed
    or not live(st.boss) or st.inside(st.boss:GetAbsOrigin(),t) then return false end
 local c=st.cfg or t.cfg or {}
 local tNow=now()
 local curZ=valid(t.brush) and t.brush:GetAbsOrigin().z or t.home.z
 t.rise=nil
 t.dropStartZ=curZ
 t.collapsed=true
 t.state="collapsed"
 t.openAt=tNow
 resetWarning(t,c)
 if c.allowBrushTilt and valid(t.brush) and t.brush.SetAbsAngles then t.brush:SetAbsAngles(0,0,0) end
 spawnBurst(F.ASSETS.rubbleFx,t.center+Vector(0,0,3),Vector(t.halfSize,t.halfSize,0))
 spawnBurst(F.ASSETS.dustLargeFx,t.center+Vector(0,0,3))
 maybeShake(st,t.center,5.5,110,0.35,780,tNow)
 maybeSound(st,t.center,SOUND_DESTROY,tNow)
 releaseChasmFx(t)
 if c.spawnAbyssMist then
  local mistEntry=spawnPersistent(t,m,F.ASSETS.abyssMistFx,t.center-Vector(0,0,120),nil)
  t.chasmFxEntry=mistEntry
  t.chasmFx=mistEntry.id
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
 local c=st.cfg or {}
 local time=now()
 local dropOffset=c.dropOffset or 820
 for _,t in pairs(st.tiles) do
  if t.collapsed and not t.hidden then
   if not valid(t.brush) then
    F.restoreAll(m,st)
    print("[WC][ET] missing brush during collapse "..t.id)
    return
   end
   local dropAge=math.max(0,time-t.openAt)
   local k=math.min(1,dropAge/c.dropTime)
   local ox,oy=0,0
   if dropAge<0.15 then
    local seed=(t.gx or 0)*1.7+(t.gy or 0)*2.3
    ox=math.sin(dropAge*95+seed)*2
    oy=math.cos(dropAge*110+seed*1.3)*2
   end
   local startZ=t.dropStartZ or t.home.z
   local z=startZ-dropOffset*k*k
   if k>=1 then
    t.brush:SetAbsOrigin(Vector(t.home.x,t.home.y,z))
    input(t,"Disable")
    t.hidden=true
   else
    t.brush:SetAbsOrigin(Vector(t.home.x+ox,t.home.y+oy,z))
   end
  elseif t.rise then
   local r=t.rise
   if not valid(t.brush) then
    t.rise=nil
    t.hidden=nil
    t.state="solid"
    F.restoreAll(m,st)
    print("[WC][ET] missing brush during rise "..t.id)
    return
   end
   if time>=r.startAt then
    if not r.started then
     r.started=true
     t.brush:SetAbsOrigin(Vector(t.home.x,t.home.y,r.startZ))
     setColor(t,{255,255,255})
     input(t,"Enable")
     t.hidden=false
     spawnBurst(F.ASSETS.dustLargeFx,t.center+Vector(0,0,3))
     maybeSound(st,t.center,SOUND_CAST,time)
    end
    local dur=math.max(0.01,r.duration or c.riseDuration or 0.80)
    local u=clamp((time-r.startAt)/dur,0,1)
    local peakU=c.risePeakU or 0.76
    local overshoot=c.riseOvershoot or 24
    local z
    if u<peakU then
     local s=u/math.max(0.001,peakU)
     local inv=1-s
     local e=1-inv*inv*inv
     z=r.startZ+(t.home.z+overshoot-r.startZ)*e
    else
     local s=(u-peakU)/math.max(0.001,1-peakU)
     local e=s*s*(3-2*s)
     z=t.home.z+overshoot*(1-e)
    end
    if u>=1 then
     t.brush:SetAbsOrigin(t.home)
     if c.allowBrushTilt and t.brush.SetAbsAngles then t.brush:SetAbsAngles(0,0,0) end
     t.rise=nil
     spawnBurst(F.ASSETS.snowKickupFx,t.center+Vector(0,0,3))
     maybeShake(st,t.center,2.0,80,0.18,600,time)
     maybeSound(st,t.center,SOUND_DESTROY,time)
     if t.warnings and next(t.warnings) then
      activateWarningVisual(t,c,m)
     else
      setColor(t,{255,255,255})
      t.state="solid"
     end
    else
     t.brush:SetAbsOrigin(Vector(t.home.x,t.home.y,z))
    end
   end
  elseif t.state=="warning" and not t.collapsed then
   if valid(t.brush) then
    t.warnStartedAt=t.warnStartedAt or time
    local elapsed=math.max(0,time-t.warnStartedAt)
    local s1End=c.warnStage1End or 0.55
    local s2End=c.warnStage2End or 1.15
    local seed=(t.gx or 0)*2.1+(t.gy or 0)*3.7
    local ox,oy,baseSag,jz,pitch,roll=0,0,0,0,0,0
    if elapsed<s1End then
     if t.warnStage~=1 then
      t.warnStage=1
      setColor(t,c.warnStage1Color or {215,210,205})
     end
     baseSag=-(c.warnStage1Sag or 0)
     jz=-math.abs(math.sin(elapsed*24+seed))*2
    elseif elapsed<s2End then
     if t.warnStage~=2 then
      t.warnStage=2
      setColor(t,c.warnStage2Color or {182,174,166})
     end
     local u2=clamp((elapsed-s1End)/math.max(0.01,s2End-s1End),0,1)
     local ampXY=3+2*u2
     ox=math.sin(elapsed*48+seed)*ampXY
     oy=math.cos(elapsed*55+seed*1.7)*ampXY
     baseSag=-4+(-(c.warnStage2Sag or 10)+4)*u2
     jz=-math.abs(math.sin(elapsed*32+seed))*1.0
     pitch=math.sin(elapsed*38+seed)*0.8
     roll=math.cos(elapsed*42+seed)*0.8
     local maxPulses=c.warnMaxDustPulses or 2
     local dustInt=c.warnDustInterval or 0.28
     t.warnDustPulses=t.warnDustPulses or 0
     if t.warnDustPulses<maxPulses and (not t.warnNextDustAt or time>=t.warnNextDustAt) then
      spawnEdgeDust(t,t.warnDustPulses)
      t.warnDustPulses=t.warnDustPulses+1
      t.warnNextDustAt=time+dustInt
     end
    else
     if t.warnStage~=3 then
      t.warnStage=3
      setColor(t,c.warnStage3Color or {148,136,126})
     end
     local s3End=math.max(s2End+0.05,c.echoStompWindup or 1.6)
     local u3=clamp((elapsed-s2End)/math.max(0.01,s3End-s2End),0,1)
     local ampXY=6
     ox=math.sin(elapsed*78+seed)*ampXY
     oy=math.cos(elapsed*89+seed*1.3)*ampXY
     baseSag=-12+(-(c.warnStage3Sag or 24)+12)*u3
     jz=-math.abs(math.sin(elapsed*45+seed))*1.5
     pitch=math.sin(elapsed*64+seed)*1.5
     roll=math.cos(elapsed*72+seed)*1.5
     if not t.warnStage3Dust then
      t.warnStage3Dust=true
      spawnBurst(F.ASSETS.dustFx,t.center+Vector(0,0,3))
     end
     if not t.warnStage3Shook then
      t.warnStage3Shook=true
      maybeShake(st,t.center,2.5,90,0.25,650,time)
      maybeSound(st,t.center,SOUND_CAST,time)
     end
    end
    t.brush:SetAbsOrigin(Vector(t.home.x+ox,t.home.y+oy,t.home.z+baseSag+jz))
    if c.allowBrushTilt and t.brush.SetAbsAngles then
     t.brush:SetAbsAngles(pitch,0,roll)
    end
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
