local X=require("winter.pack_common")
local BossImmunity=require("winter.boss_immunity")
local ArenaCfg=require("winter.arena_cfg")
local C=X.cfg.sven
if LinkLuaModifier then
 LinkLuaModifier("modifier_wc_sven_bolt_flight","winter/modifier_wc_sven_bolt_flight",rawget(_G,"LUA_MODIFIER_MOTION_BOTH") or 3)
end
local S={}
local function sfStat(h,key)
 if IsServer and not IsServer() then return 0 end
 if not h or (h.IsNull and h:IsNull()) or not h.GetPlayerOwnerID then return 0 end
 local okP,pid=pcall(h.GetPlayerOwnerID,h)
 if not okP or type(pid)~="number" or pid<0 then return 0 end
 local ok,sf=pcall(require,"winter.snowflakes")
 if not ok or type(sf)~="table" or type(sf.getStat)~="function" then return 0 end
 local okV,val=pcall(sf.getStat,pid,key,h)
 return (okV and type(val)=="number") and val or 0
end
local LIGHTNING_FX="particles/units/heroes/hero_sven/sven_spell_storm_bolt_lightning.vpcf"
local function clampCourt(pos,unit)
 if not pos then return pos end
 local center=(unit and unit._wcArenaCenter) or Vector(0,0,pos.z or 0)
 if ArenaCfg and ArenaCfg.clampPointToCourt then
  return ArenaCfg.clampPointToCourt(center,pos)
 end
 return pos
end
local function clampStepToCourt(cur,dest,unit)
 if not dest or not cur then return dest end
 local center=(unit and unit._wcArenaCenter) or Vector(0,0,dest.z or 0)
 local lim=(ArenaCfg and ArenaCfg.courtLimit and ArenaCfg.courtLimit()) or 1720
 if math.abs(cur.x-center.x)>lim or math.abs(cur.y-center.y)>lim then return cur end
 return clampCourt(dest,unit)
end
local function cleanupCtxAnchors(ctx)
 if not ctx or not ctx.activeAnchors then return end
 for ent in pairs(ctx.activeAnchors) do
  ctx.activeAnchors[ent]=nil
  X.remove(ent)
 end
end
local function clearCtxLinks(a,ctx)
 if not X.valid(a) or not a.links then return end
 if ctx and ctx.linkIds then
  for id in pairs(ctx.linkIds) do
   a.links[id]=nil
   ctx.linkIds[id]=nil
  end
 end
 if not next(a.links) then a.links=nil end
end
local function findBounceTarget(h,ctx,target,q)
 if ctx.index>ctx.maxBounces then return nil end
 local fallback
 for _,v in ipairs(X.all(h,q,C.bounce+sfStat(h,"sven_4"),true)) do
  if v~=target and (v~=h or not h:HasScepter()) and (v.winterFoe or (v:IsRealHero() and v:GetTeamNumber()==h:GetTeamNumber())) and not v:IsMagicImmune() then
   if not ctx.seen[v] then return v end
   fallback=fallback or v
  end
 end
 if fallback then
  ctx.seen=target and {[target]=true} or {}
  return fallback
 end
 return nil
end
local function impactAt(h,a,o,ctx,target,q,isScepter)
 if X.live(target) then ctx.seen[target]=true end
 local r=o:GetSpecialValueFor("bolt_aoe")
 local damage=o:GetAbilityDamage()+(isScepter and o:GetSpecialValueFor("scepter_bonus_damage") or 0)+sfStat(h,"sven_1")
 local stun=o:GetSpecialValueFor("bolt_stun_duration")+sfStat(h,"sven_2")
 EmitSoundOnLocationWithCaster(q,"Hero_Sven.StormBoltImpact",h)
 X.pop("impact",q,r)
 X.area(h,a,q,r,damage,stun)
 if X.live(target) and target~=h and target:GetTeamNumber()==h:GetTeamNumber() and not target.winterFoe and not target:IsMagicImmune() then
  target:AddNewModifier(h,a,"modifier_stunned",{duration=stun*C.friendly})
  X.hurt(h,a,target,damage*C.friendly)
 end
end
function S.bolt(a)
 local h=a:GetCaster()
 local o=X.original(a)
 if not o then return end
 -- R7 §17.3.2: Strictly 4 additional bounces after the initial hit (5 total hits),
 -- each flying from the previous impact location with ZERO extra mana cost!
 local ctx={maxBounces=4+math.floor(sfStat(h,"sven_5")+0.5),epoch=X.epoch,seen={},index=0,activeAnchors={},linkIds={}}
 local target0=a:GetCursorTarget()
 if h:HasScepter() then
  if target0==h then return end
  if not X.live(h) or not X.live(target0) or h.wcGone or ctx.epoch~=X.epoch or not a:IsActivated() then return end
  local baseSpeed=math.max(1,tonumber(o:GetSpecialValueFor("bolt_speed")) or 1000)
  local scepterSpeed=math.max(1300,baseSpeed*1.3)
  local prevMod=h:FindModifierByName("modifier_wc_sven_bolt_flight")
  if prevMod and prevMod.Destroy then prevMod:Destroy() end
  ctx.index=1
  local flightCtx={
   ability=a,
   target=target0,
   lastPos=target0:GetAbsOrigin(),
   speed=scepterSpeed,
   arrivalDist=64,
   maxFlightTime=10.0,
   segmentTimeout=4.0,
   epoch=ctx.epoch,
   getEpoch=function() return X.epoch end,
   hideCaster=false,
   boltFx=X.fx.bolt,
   lightningFx=X.fx.boltLightning or LIGHTNING_FX,
   clampFn=function(pos) return clampCourt(pos,h) end,
   onArrive=function(hitPos,hitTarget)
    if not X.live(h) or ctx.epoch~=X.epoch or h.wcGone then return nil end
    local q=(X.live(hitTarget) and hitTarget:GetAbsOrigin()) or hitPos
    X.log("BOLT_SCEPTER",h,hitTarget,ctx.index,q)
    impactAt(h,a,o,ctx,hitTarget,q,true)
    if not X.live(h) or not X.valid(a) or not a:IsActivated() or ctx.epoch~=X.epoch or h.wcGone then return nil end
    local nxt=findBounceTarget(h,ctx,hitTarget,q)
    if nxt then
     ctx.index=ctx.index+1
     return nxt,nxt:GetAbsOrigin()
    end
    X.log("CHAIN_END",h,nil,ctx.index)
    return nil
   end,
   onCleanup=function()
    cleanupCtxAnchors(ctx)
    clearCtxLinks(a,ctx)
   end,
  }
  h._wcBoltFlightCtx=flightCtx
  h:EmitSound("Hero_Sven.StormBolt")
  X.log("BOLT_SCEPTER_START",h,target0,scepterSpeed)
  local mod=h:AddNewModifier(h,a,"modifier_wc_sven_bolt_flight",{duration=12.0})
  if not mod then
   if h._wcBoltFlightCtx==flightCtx then h._wcBoltFlightCtx=nil end
   X.log("BOLT_SCEPTER_FAIL",h,target0)
  end
  return
 end
 local fly
 local function nextTarget(target,q)
  if ctx.index>ctx.maxBounces then X.log("CHAIN_END",h,nil,ctx.index) return end
  X.timer(h,C.repeatDelay,function()
   if not X.live(h) or not X.valid(a) or not a:IsActivated() then return end
   local nxt=findBounceTarget(h,ctx,target,q)
   if nxt then fly(target,nxt,q) else X.log("CHAIN_END",h,nil,ctx.index) end
  end)
 end
 fly=function(from,u,p)
  if not X.live(h) or not X.live(u) or h.wcGone or ctx.epoch~=X.epoch or not a:IsActivated() then return end
  -- No extra mana cost on R7 4-bounce chain!
  local speed=math.max(1,tonumber(o:GetSpecialValueFor("bolt_speed")) or 1000)
  -- Fly explicitly from the previous hit location p (never snapping back to Sven when from died/removed/moved!)
  local anchor
  local function cleanupAnchor()
   if anchor then
    local ent=anchor
    anchor=nil
    ctx.activeAnchors[ent]=nil
    X.remove(ent)
   end
  end
  local isBounce=ctx.index>0
  local srcEnt
  local srcAttach=DOTA_PROJECTILE_ATTACHMENT_NONE
  local useSourceLoc=false
  if not isBounce then
   srcEnt=h
  elseif X.live(from) and from~=h and (from:GetAbsOrigin()-p):Length2D()<=64 then
   srcEnt=from
   srcAttach=DOTA_PROJECTILE_ATTACHMENT_HITLOCATION
  else
   -- Previous target died, was removed, became nil, or moved away during repeatDelay.
   -- Spawn a short-lived invisible anchor thinker at exact impact position p.
   local aEnt=CreateUnitByName("npc_dota_thinker",p,false,h,h,h:GetTeamNumber())
   if X.valid(aEnt) then
    anchor=aEnt
    ctx.activeAnchors[aEnt]=true
    if aEnt.SetAbsOrigin then aEnt:SetAbsOrigin(p) end
    if aEnt.AddNewModifier then aEnt:AddNewModifier(h,a,"modifier_wc_sven_anchor",{duration=C.anchorLife or 6.5}) end
    require("winter.trace").entityCreate(aEnt,"sven_bolt_anchor",nil)
    srcEnt=aEnt
    srcAttach=DOTA_PROJECTILE_ATTACHMENT_NONE
    useSourceLoc=true
   elseif SpawnEntityFromTableSynchronous then
    local tEnt=SpawnEntityFromTableSynchronous("info_target",{origin=p})
    if X.valid(tEnt) then
     anchor=tEnt
     ctx.activeAnchors[tEnt]=true
     if tEnt.SetAbsOrigin then tEnt:SetAbsOrigin(p) end
     require("winter.trace").entityCreate(tEnt,"sven_bolt_anchor",nil)
     srcEnt=tEnt
     srcAttach=DOTA_PROJECTILE_ATTACHMENT_NONE
     useSourceLoc=true
    end
   end
   if not srcEnt then
    X.log("BOLT_ANCHOR_FAIL",h,u,p,ctx.index)
    return
   end
  end
  local lastTargetPos=u:GetAbsOrigin()
  local opts={Target=u,Source=srcEnt,Ability=a,
   EffectName=X.fx.bolt,iMoveSpeed=speed,bDodgeable=true,bProvidesVision=true,iVisionRadius=225,iVisionTeamNumber=h:GetTeamNumber(),
   iSourceAttachment=srcAttach}
  -- Omit vSourceLoc on live entity launches so Source + iSourceAttachment never conflict.
  if useSourceLoc then
   opts.vSourceLoc=p+Vector(0,0,80)
  end
  local id=ProjectileManager:CreateTrackingProjectile(opts)
  if not id then cleanupAnchor() return end
  ctx.index=ctx.index+1
  h:EmitSound("Hero_Sven.StormBolt")
  X.log("BOLT",h,u,id,ctx.index,false)
  a.links=a.links or {}
  ctx.linkIds[id]=true
  a.links[id]=function(target,pos)
   a.links[id]=nil
   ctx.linkIds[id]=nil
   cleanupAnchor()
   if not X.live(h) or ctx.epoch~=X.epoch or h.wcGone then return end
   if not X.live(target) then
    -- Target died mid-flight: preserve bounce chain from the last known location.
    local lostPos=pos or lastTargetPos or p
    X.log("BOLT_TARGET_LOST",h,target,lostPos,ctx.index)
    nextTarget(nil,lostPos)
    return
   end
   local q=target:GetAbsOrigin()
   impactAt(h,a,o,ctx,target,q,false)
   nextTarget(target,q)
  end
  local prev,used=p,{}
  local timeout=X.now()+6
  X.timer(h,0,function()
   if not X.valid(a) or not a.links or not a.links[id] or X.now()>timeout or not X.live(h) then return end
   local pm=ProjectileManager
   if pm.GetTrackingProjectileLocation and pm.DestroyTrackingProjectile then
    local pos=pm:GetTrackingProjectileLocation(id)
    local cross=pos and require("winter.io_r7").crossing(prev,pos,used)
    prev=pos or prev
    if cross and X.live(u) then
     opts.Source=nil
     opts.iSourceAttachment=nil
     opts.vSourceLoc=cross.dest
     local nextId=pm:CreateTrackingProjectile(opts)
     if nextId then
      local old=id
      a.links[nextId],a.links[old]=a.links[old],nil
      ctx.linkIds[nextId],ctx.linkIds[old]=true,nil
      id,prev,used[cross.pair]=nextId,cross.dest,true
      pm:DestroyTrackingProjectile(old)
     end
    end
   end
   return .02
  end,function()
   if X.valid(a) and a.links then a.links[id]=nil end
   ctx.linkIds[id]=nil
   cleanupAnchor()
  end)
 end
 fly(h,target0,h:GetAbsOrigin())
end
function S.inWave(along,lateral,last,dist,width)
 local w=width or C.width
 return along>=last-1 and along<=dist and lateral<=w/2
end
function S.wave(m,e)
 local h,u=m.h,e.target
 if not X.valid(u) then return end
 if h.PassivesDisabled and h:PassivesDisabled() then return end
 local a=h:FindAbilityByName("sven_great_cleave")
 if not a or a:GetLevel()<1 then return end
 m.swings=((m.swings or 0)+1)%C.third
 if m.swings~=0 then return end
 m:record(2,u)
 local dir=u:GetAbsOrigin()-h:GetAbsOrigin()
 dir.z=0
 dir=dir:Length2D()>1 and dir:Normalized() or h:GetForwardVector()
 local p=h:GetAbsOrigin()
 local width=C.width+sfStat(h,"sven_8")
 local length=C.length+sfStat(h,"sven_9")
 local damage=((e.original_damage or 0)>0 and e.original_damage or h:GetAverageTrueAttackDamage(u))*(a:GetSpecialValueFor("great_cleave_damage")+sfStat(h,"sven_6"))/100
 local start=X.now()
 local seen,last={},0
 local fronts={}
 for i=-1,1 do
  local off=Vector(-dir.y,dir.x,0)*(i*width/3)+Vector(0,0,55)
  local fx=X.particle("wave",p+off)
  ParticleManager:SetParticleControl(fx,1,dir*C.speed)
  ParticleManager:SetParticleControlForward(fx,0,dir)
  table.insert(fronts,{fx,off})
 end
 h:EmitSound("Hero_Sven.GreatCleave")
 X.log("WAVE_CREATE",h,u,damage,dir,width)
 X.timer(h,0,function()
  local dist=math.min(length,(X.now()-start)*C.speed)
  local q=p+dir*dist
  for _,f in ipairs(fronts) do ParticleManager:SetParticleControl(f[1],0,GetGroundPosition(q,h)+f[2]) end
  for _,v in ipairs(X.all(h,q,width/2+dist-last)) do
   local d=v:GetAbsOrigin()-p
   local along=d:Dot(dir)
   if v.winterFoe and not seen[v] and S.inWave(along,(d-dir*along):Length2D(),last,dist,width) then
    seen[v]=true
    X.pop("slash",nil,nil,v) v:EmitSound("Hero_Sven.GreatCleave")
    X.log("WAVE_HIT",h,v,along)
    X.hurt(h,a,v,damage,true)
   end
  end
  last=dist
  if dist<length then return .025 end
 end,function() for _,f in ipairs(fronts) do X.cut(f[1]) end end)
end
local function isMotionControlled(v)
 return (v.IsCurrentlyHorizontalMotionControlled and v:IsCurrentlyHorizontalMotionControlled())
  or (v.IsCurrentlyVerticalMotionControlled and v:IsCurrentlyVerticalMotionControlled())
end
local function settlePushed(m,keep)
 if m.pushedCreeps then
  for v in pairs(m.pushedCreeps) do
   if (not keep or not keep[v]) and X.live(v) and not isMotionControlled(v) then
    FindClearSpaceForUnit(v,GetGroundPosition(v:GetAbsOrigin(),v),false)
   end
  end
 end
 m.pushedCreeps=(keep and next(keep)) and keep or nil
end
function S.tick(m)
 local h,t=m.h,X.now()
 local p=h:GetAbsOrigin()
 local moved=m.lastStep and (p-m.lastStep):Length2D() or 0
 local dt=m.lastTickAt and (t-m.lastTickAt) or 0.03
 m.lastStep=p
 m.lastTickAt=t
 dt=math.max(0,math.min(0.05,dt))
 if m.on[3]~=1 then settlePushed(m) return end
 local active=h:HasModifier("modifier_sven_warcry") or h:HasModifier("modifier_sven_warcry_barrier")
 if active then m.crySeen=true end
 -- Fallback for builds where the self buff has no exposed modifier.
 if not active and (m.crySeen or t>=(m.cryEnd or 0)) then settlePushed(m) return end
 -- R7 §14.3: Warcry smooth velocity-bounded creep push (no instant snaps, no damage, no stun, never pushes bosses)
 if moved>2 and moved<96 and dt>0 and not h:IsStunned() and not h:IsRooted() and not isMotionControlled(h) then
  local fwd=h:GetForwardVector()
  fwd=Vector(fwd.x,fwd.y,0)
  fwd=fwd:Length2D()>0.01 and fwd:Normalized() or Vector(1,0,0)
  local side=Vector(-fwd.y,fwd.x,0)
  local pushSpeed=C.pushSpeed or 420
  local pushMax=C.pushMaxStep or 15
  local pushRadius=C.pushRadius or 175
  local pushInner=C.pushInner or 165
  local step=math.min(pushMax,pushSpeed*dt)
  local activePush={}
  for _,v in ipairs(X.all(h,p,pushRadius)) do
   local isBoss=BossImmunity.isBoss(v)
   if v.winterFoe and not isBoss and not v.wcPractice and not v.wcDummy and X.live(v) and not isMotionControlled(v) then
    local cur=v:GetAbsOrigin()
    local rel=cur-p
    rel.z=0
    local dist=rel:Length2D()
    if dist>1 and dist<pushInner and rel:Dot(fwd)>=-0.2*dist then
     local sign=(rel:Dot(side)>=0) and 1 or -1
     local pushDir=(side*sign*0.75+rel:Normalized()*0.25):Normalized()
     local goal=clampStepToCourt(cur,cur+pushDir*step,h)
     local safeDest=X.safe(v,cur,goal)
     local navOk=not GridNav or ((not GridNav.IsTraversable or GridNav:IsTraversable(safeDest)) and (not GridNav.IsBlocked or not GridNav:IsBlocked(safeDest)))
     if navOk and (safeDest-cur):Length2D()>0.1 then
      v:SetAbsOrigin(safeDest)
      activePush[v]=true
     end
    end
   end
  end
  settlePushed(m,activePush)
 else
  settlePushed(m)
 end
 if moved>1 and moved<96 and not isMotionControlled(h) then m.stride=t+.06 end
 if t>(m.stride or -1) or t<(m.swingAt or -1) or h:IsStunned() or h:IsDisarmed() or h:IsChanneling() or h:IsHexed() then return end
 local dir=h:GetForwardVector()
 for _,v in ipairs(X.all(h,p,C.reach)) do
  local delta=v:GetAbsOrigin()-p
  if (v.winterFoe or v.wcDummy) and delta:Dot(dir)>=C.cone*delta:Length2D() and not v:IsAttackImmune() then
   local delay=math.max(.03,h:GetSecondsPerAttack(false))
   m.swingAt=t+delay
   m:record(3,v)
   local hp=v:GetHealth()
   h:PerformAttack(v,true,true,true,false,false,false,true)
   X.log("WARCRY_ATTACK",h,v,hp,X.valid(v) and v:GetHealth(),delay,dir,moved)
   h:EmitSound("Hero_Sven.GreatCleave")
   h:StartGestureWithPlaybackRate(ACT_DOTA_ATTACK,math.min(4,math.max(1,.8/delay)))
   local slash=X.particle("slash",nil,nil,h)
   if slash then
    ParticleManager:SetParticleControlForward(slash,0,dir)
    ParticleManager:SetParticleControl(slash,1,p+dir*C.reach)
    ParticleManager:ReleaseParticleIndex(slash)
    require("winter.trace").particleDestroy(slash)
   end
   X.pop("swing",nil,nil,h)
   break
  end
 end
end
function S.dummy(a)
 local h=a:GetCaster()
 local o=X.original(a)
 if C.keepGod then
  local gsDur=C.godLife+sfStat(h,"sven_14")
  local gsDmg=sfStat(h,"sven_13")
  local ok,err=pcall(function() o:OnSpellStart() end)
  if not ok then print("[WC] ERROR native gods strength "..tostring(err)) end
  if not h:HasModifier("modifier_sven_gods_strength") then
   h._wcGsSkipDur=true
   local okAdd,errAdd=pcall(h.AddNewModifier,h,h,o,"modifier_sven_gods_strength",{duration=gsDur})
   h._wcGsSkipDur=nil
   if not okAdd then print("[WC] ERROR fallback gods strength "..tostring(errAdd)) end
   h._wcGsDurAt=X.now()
  end
  if gsDmg>0 and h.AddNewModifier then
   local gs=h.FindModifierByName and h:FindModifierByName("modifier_sven_gods_strength")
   local rem=(gs and gs.GetRemainingTime and gs:GetRemainingTime()) or 0
   local bonusDur=(rem>0) and rem or gsDur
   h:AddNewModifier(h,o,"modifier_wc_gods_strength_bonus",{duration=bonusDur,dmg_pct=gsDmg})
   h._wcGsBonusAt=X.now()
  end
 else h:EmitSound("Hero_Sven.GodsStrength") end
 local u=CreateUnitByName("npc_wc_target",a:GetCursorPosition(),true,nil,nil,DOTA_TEAM_BADGUYS)
 if not u then return end
 u.wcDummy=true
 u:SetBaseMaxHealth(C.hits) u:SetMaxHealth(C.hits) u:SetHealth(C.hits)
 u:AddNewModifier(h,a,"modifier_wc_target",{duration=C.dummyLife})
 X.log("DUMMY",h,u,u:GetHealth())
 X.timer(h,C.dummyLife,function() end,function() X.remove(u) end)
end
return S

