local X=require("winter.pack_common")
local BossImmunity=require("winter.boss_immunity")
local ArenaCfg=require("winter.arena_cfg")
local C=require("winter.second_cfg").pudge
local P={}
local function clampStepToCourt(cur,dest,unit)
 if not dest or not cur then return dest end
 local center=(unit and unit._wcArenaCenter) or Vector(0,0,dest.z or 0)
 local lim=(ArenaCfg and ArenaCfg.courtLimit and ArenaCfg.courtLimit()) or 1720
 if math.abs(cur.x-center.x)>lim or math.abs(cur.y-center.y)>lim then return cur end
 if ArenaCfg and ArenaCfg.clampPointToCourt then
  return ArenaCfg.clampPointToCourt(center,dest)
 end
 return dest
end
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
-- Preliminary R7 §17.3.3 tuning ([П] — not final balance)
P.CFG={
 innateStrBonusPct=0.50,    -- [П] +50% Strength from bonus/non-base sources
 rotHealReductionPct=-25,   -- [П] -25% incoming heal amplification while passive Rot runs
 rotRegenReductionPct=-25,  -- [П] -25% HP regen amplification while passive Rot runs
 rotPushCooldown=13.0,      -- [П] 12-15s CD for active gas push forward
 rotCloudRadiusMin=380,     -- [П] minimum radius for enlarged stationary gas cloud
 rotCloudRadiusMult=1.35,   -- [П] multiplier over C.radius for stationary cloud
 rotPushDist=420,           -- [П] gas push forward distance
 rotPushTime=0.32,          -- [П] gas push arc duration
 rotPushHeight=75,          -- [П] gas push arc height
 rotAuraMinRadius=250,      -- [П] minimum passive Rot aura radius
 rotAuraMinDps=30,          -- [П] minimum passive Rot aura DPS
}
-- Ringmaster Whoopee Cushion VFX paths verified in local_vpk_cache/auto-7052/auto/vpk_paths.txt:96870-96871.
-- Control point semantics (CP0=origin, CP1=radius) and Ringmaster soundevent name remain UNVERIFIED_L3.
P.ASSETS={
 gasCloudFx="particles/units/heroes/hero_ringmaster/ringmaster_innate_whoopee_cushion_cloud.vpcf",
 gasBurstFx="particles/units/heroes/hero_ringmaster/ringmaster_innate_whoopee_cushion_burst.vpcf",
 gasPushSound="Hero_Pudge.AttackHookRetract",
}
if LinkLuaModifier then
 LinkLuaModifier("modifier_wc_pudge_innate","wc_second",LUA_MODIFIER_MOTION_NONE)
 LinkLuaModifier("modifier_wc_rot_self","wc_second",LUA_MODIFIER_MOTION_NONE)
 LinkLuaModifier("modifier_wc_rot_slow_bonus","wc_second",LUA_MODIFIER_MOTION_NONE)
end
modifier_wc_pudge_innate=class({})
function modifier_wc_pudge_innate:IsHidden() return false end
function modifier_wc_pudge_innate:IsDebuff() return false end
function modifier_wc_pudge_innate:IsPurgable() return false end
function modifier_wc_pudge_innate:RemoveOnDeath() return false end
function modifier_wc_pudge_innate:GetTexture() return "pudge_flesh_heap" end
function modifier_wc_pudge_innate:DeclareFunctions() return {MODIFIER_PROPERTY_STATS_STRENGTH_BONUS} end
function modifier_wc_pudge_innate:GetModifierBonusStats_Strength() return self:GetStackCount() end
modifier_wc_rot_self=class({})
function modifier_wc_rot_self:IsHidden() return false end
function modifier_wc_rot_self:IsDebuff() return true end
function modifier_wc_rot_self:IsPurgable() return false end
function modifier_wc_rot_self:GetTexture() return "pudge_rot" end
function modifier_wc_rot_self:DeclareFunctions() return {MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_TARGET,MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE} end
function modifier_wc_rot_self:GetModifierHealAmplify_PercentageTarget() return P.CFG.rotHealReductionPct end
function modifier_wc_rot_self:GetModifierHPRegenAmplify_Percentage() return P.CFG.rotRegenReductionPct end
modifier_wc_rot_slow_bonus=class({})
function modifier_wc_rot_slow_bonus:IsHidden() return true end
function modifier_wc_rot_slow_bonus:IsDebuff() return true end
function modifier_wc_rot_slow_bonus:IsPurgable() return false end
function modifier_wc_rot_slow_bonus:GetTexture() return "pudge_rot" end
function modifier_wc_rot_slow_bonus:OnCreated(kv)
 self.slowPct=0
 if IsServer() then
  self.slowPct=math.max(0,tonumber(kv and kv.slow_pct) or 0)
  if self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
  if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
 end
end
function modifier_wc_rot_slow_bonus:OnRefresh(kv)
 if IsServer() then
  self.slowPct=math.max(0,tonumber(kv and kv.slow_pct) or 0)
  if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
 end
end
function modifier_wc_rot_slow_bonus:AddCustomTransmitterData() return {slowPct=self.slowPct or 0} end
function modifier_wc_rot_slow_bonus:HandleCustomTransmitterData(d) if d then self.slowPct=math.max(0,tonumber(d.slowPct) or 0) end end
function modifier_wc_rot_slow_bonus:DeclareFunctions() return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE} end
function modifier_wc_rot_slow_bonus:GetModifierMoveSpeedBonus_Percentage()
 local v=self.slowPct or 0
 return v>0 and -v or 0
end
function P.computeInnateBonusStr(baseStr,totalStr,lastAppliedBonus)
 local base=math.max(0,tonumber(baseStr) or 0)
 local total=tonumber(totalStr) or 0
 local applied=math.max(0,tonumber(lastAppliedBonus) or 0)
 local rawTotal=total-applied
 local sourceStr=math.max(0,rawTotal-base)
 return math.floor(sourceStr*(P.CFG.innateStrBonusPct or 0.50)+0.5)
end
local function syncInnateStr(m)
 local h=m and m.h
 if not X.live(h) or not h.GetStrength or not h.GetBaseStrength then return end
 local mod=h.FindModifierByName and h:FindModifierByName("modifier_wc_pudge_innate")
 local applied=(mod and mod.GetStackCount and mod:GetStackCount()) or 0
 local broken=h.PassivesDisabled and h:PassivesDisabled()
 local target=broken and 0 or P.computeInnateBonusStr(h:GetBaseStrength(),h:GetStrength(),applied)
 if target>0 then
  if not mod and h.AddNewModifier then
   mod=h:AddNewModifier(h,nil,"modifier_wc_pudge_innate",{})
  end
  if mod then
   if mod:GetStackCount()~=target or m.innateBonusStr~=target then
    mod:SetStackCount(target)
    m.innateBonusStr=target
    if h.CalculateStatBonus then h:CalculateStatBonus(true) end
   end
  end
 else
  if mod and mod.Destroy then mod:Destroy() end
  if (m.innateBonusStr or 0)~=0 then
   m.innateBonusStr=0
   if h.CalculateStatBonus then h:CalculateStatBonus(true) end
  end
 end
end
local function stopPassiveRot(m)
 if not m then return end
 local h=m.h
 local hadRot=m.rotFx~=nil or m.rotSoundOn or m.rotWasActive
 if m.rotFx then
  X.cut(m.rotFx)
  m.rotFx=nil
  m.rotFxRadius=nil
 end
 -- Defensive stop only: passive Rot no longer emits Hero_Pudge.Rot (Package 5 §14 owner ruling).
 if hadRot then
  if X.valid(h) and h.StopSound then h:StopSound("Hero_Pudge.Rot") end
  m.rotSoundOn=nil
  m.rotWasActive=nil
 end
 if X.valid(h) and h.RemoveModifierByName and (not h.HasModifier or h:HasModifier("modifier_wc_rot_self")) then
  h:RemoveModifierByName("modifier_wc_rot_self")
 end
end
local function startPassiveRot(m,a,auraR)
 local h=m.h
 if not m.rotFx then
  m.rotFx=X.particle("rot",nil,auraR,h)
  m.rotFxRadius=auraR
 elseif m.rotFxRadius~=auraR and ParticleManager then
  ParticleManager:SetParticleControl(m.rotFx,1,Vector(auraR,auraR,auraR))
  m.rotFxRadius=auraR
 end
 m.rotWasActive=true
 m.rotSoundOn=nil
 if h.AddNewModifier and (not h.HasModifier or not h:HasModifier("modifier_wc_rot_self")) then
  h:AddNewModifier(h,a,"modifier_wc_rot_self",{})
 end
end
wc_reverse_hook=class({})
function wc_reverse_hook:GetCastRange(p,u)
 local c=self.GetCaster and self:GetCaster() or nil
 local o=c and c.FindAbilityByName and c:FindAbilityByName("pudge_meat_hook")
 return (o and o.GetCastRange and o:GetCastRange(p,u) or 0)+sfStat(c,"pudge_2")
end
function wc_reverse_hook:GetCooldown(l)
 local c=self.GetCaster and self:GetCaster() or nil
 local o=c and c.FindAbilityByName and c:FindAbilityByName("pudge_meat_hook")
 local base=(o and o.GetCooldown and o:GetCooldown(l)) or 0
 return base>0 and math.max(0.1,base+sfStat(c,"pudge_3")) or 0
end
function wc_reverse_hook:OnSpellStart()
 local h=self:GetCaster()
 local o=h and h.FindAbilityByName and h:FindAbilityByName("pudge_meat_hook")
 if not o then return end
 local forced=h.wcForceHook and (not h.wcForceHookUntil or X.now()<=h.wcForceHookUntil)
 h.wcForceHook=nil h.wcForceHookUntil=nil
 if not forced and not self:ShouldAltCast() then
  local cursorPos=self:GetCursorPosition()
  X.log("NATIVE_HOOK",h,nil,cursorPos)
  if h.SetCursorPosition then h:SetCursorPosition(cursorPos) end
  o:OnSpellStart()
  return
 end
 local start=h:GetAbsOrigin()
 local dir=self:GetCursorPosition()-start dir.z=0
 if dir:Length2D()<0.01 then dir=h:GetForwardVector() dir.z=0 end
 dir=dir:Length2D()>0.01 and dir:Normalized() or Vector(1,0,0)
 local speed=o:GetSpecialValueFor("hook_speed")
 local width=o:GetSpecialValueFor("hook_width")
 local limit=self:GetCastRange(start,nil)+h:GetCastRangeBonus()
 local chain=X.particle("hook",nil,nil,h)
 local pm=ParticleManager
 local hand=h:ScriptLookupAttachment("attach_weapon_chain_rt")
 if hand and hand>0 then
  pm:SetParticleControlEnt(chain,0,h,PATTACH_POINT_FOLLOW,"attach_weapon_chain_rt",start,true)
 else pm:SetParticleControlEnt(chain,0,h,PATTACH_ABSORIGIN_FOLLOW,"",start,true) end
 pm:SetParticleControl(chain,2,Vector(speed,limit,width))
 pm:SetParticleControl(chain,3,Vector(60,0,0))
 pm:SetParticleControl(chain,7,Vector(1,0,0))
 local tip=start
 local travelled,route,tail=0,nil,nil
 local function joinChain()
  if tail then X.cut(tail) tail=nil end
  route=nil
 end
 local target,lock,back
 local last=X.now()
 h:EmitSound("Hero_Pudge.AttackHookExtend")
 X.timer(h,0,function()
  if not X.live(h) or h:IsHexed() then return end
  local t=X.now() local dt=math.min(.1,t-last) last=t
  local p=h:GetAbsOrigin()
  if target then
   if h:HasModifier("modifier_stunned") or not X.live(target) or target.wcInside or not X.valid(lock) or h:IsCurrentlyHorizontalMotionControlled() or h:IsCurrentlyVerticalMotionControlled() or t>back then return end
   tip=target:GetAbsOrigin()
   if route then
    if not route.pair.active then return end
    local io=require("winter.io_r7")
    local key=h:entindex()
    local tp,dest=io.stepUnitPortalCheck(route.pair,key,p,false)
    if tp then
     FindClearSpaceForUnit(h,Vector(dest.x,dest.y,dest.z),true)
     p=h:GetAbsOrigin()
     joinChain()
    elseif (p-route.dest):Length2D()<=io.CFG.portalExitLockoutRadius then
     joinChain()
    end
   end
   local delta=(route and route.entry or tip)-p delta.z=0
   local dist=delta:Length2D()
   local stop=route and 0 or C.stop
   if dist>stop then
    dir=delta:Normalized()
    local step=math.min(dist-stop,C.pull*dt)
    local q=X.safe(h,p,clampStepToCourt(p,p+dir*step,h))
    local navOk=not GridNav or ((not GridNav.IsTraversable or GridNav:IsTraversable(q)) and (not GridNav.IsBlocked or not GridNav:IsBlocked(q)))
    if not navOk or (step>1 and (q-p):Length2D()<1) then X.log("HOOK_BLOCK",h,target,p) return end
    h:SetAbsOrigin(q) h:SetForwardVector(dir)
   end
   if not route and (tip-h:GetAbsOrigin()):Length2D()<=C.stop+8 then
    X.pop("hookhit",nil,nil,target) h:EmitSound("Hero_Pudge.Hook.Landed")
    X.log("HOOK_IMPACT",h,target,h:GetAbsOrigin())
    for _,v in ipairs(X.all(h,tip,C.impact,true)) do
     local from=v:GetAbsOrigin()
     if v~=h and (v.winterFoe or v:IsRealHero()) and (v==target or (from-h:GetAbsOrigin()):Normalized():Dot(dir)>C.cone) then
      if v.winterFoe then X.hurt(h,self,v,C.bonus) end
      if X.live(v) and not BossImmunity.isBoss(v) then
       X.arc(h,self,v,X.safe(v,from,clampStepToCourt(from,from+dir*C.push,h)),C.time,95,function(q) X.log("HOOK_PUSH",h,v,from,q) end)
      end
     end
    end
    return
   end
  elseif back then
   local d=(route and route.dest or p)-tip
   if d:Length2D()<=dt*speed+5 then
    if not route then return end
    tip=route.at
    joinChain()
   else tip=tip+d:Normalized()*speed*dt end
  else
   local prev=tip
   local step=math.min(limit-travelled,speed*dt)
   tip=prev+dir*step
   local cross=not route and require("winter.io_r7").crossing(prev,tip)
   if cross then
    tip=cross.at
    step=step*cross.t
   end
   travelled=travelled+step
   for _,v in ipairs(FindUnitsInLine(h:GetTeamNumber(),prev,tip,nil,width,DOTA_UNIT_TARGET_TEAM_BOTH,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,0)) do
    if v~=h and (v.winterFoe or v:IsRealHero()) and not v.wcInside then
     target=v tip=v:GetAbsOrigin()
     lock=X.lock(h,self,h,C.flightLimit) back=t+C.flightLimit
     h:EmitSound("Hero_Pudge.AttackHookRetract")
     if v.winterFoe then
      local dealt=ApplyDamage({victim=v,attacker=h,ability=self,damage=o:GetSpecialValueFor("damage")+sfStat(h,"pudge_1"),damage_type=DAMAGE_TYPE_PURE})
      X.log("HOOK_HIT",h,v,dealt)
     end
     break
    end
   end
   if not target and cross then
    route=cross
    tip=cross.dest
    tail=X.particle("hook",tip+Vector(0,0,90))
    pm:SetParticleControl(tail,2,Vector(speed,limit,width))
    pm:SetParticleControl(tail,3,Vector(60,0,0))
    pm:SetParticleControl(tail,7,Vector(1,0,0))
   end
   if not target and travelled>=limit-1 then back=true end
  end
  if tail then pm:SetParticleControl(chain,1,route.at+Vector(0,0,90)) end
  pm:SetParticleControl(tail or chain,1,tip+Vector(0,0,90))
  return .02
 end,function()
  joinChain()
  X.cut(chain)
  if lock then X.release(h,lock) end
  if X.valid(h) then h:StopSound("Hero_Pudge.AttackHookExtend") h:StopSound("Hero_Pudge.AttackHookRetract") end
 end)
end
modifier_wc_inside=class({})
function modifier_wc_inside:IsPurgable() return false end
function modifier_wc_inside:CheckState()
 return {[MODIFIER_STATE_OUT_OF_GAME]=true,[MODIFIER_STATE_INVULNERABLE]=true,[MODIFIER_STATE_STUNNED]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true,[MODIFIER_STATE_NO_HEALTH_BAR]=true}
end
local function detach(list,u)
 for i=#list,1,-1 do if list[i]==u then table.remove(list,i) end end
end
function P.eat(m,u,a,opts)
 local h=m.h
 m.belly=m.belly or {}
 if not X.live(u) or not X.ordinary(u) or u.wcInside or #m.belly>=C.slots or u:HasModifier("modifier_wc_flight") or (u.HasModifier and u:HasModifier("modifier_pudge_dismember")) then return end
 local mod=u:AddNewModifier(h,a,"modifier_wc_inside",{})
 if not mod then return end
 u.wcInside=true u:AddNoDraw()
 if m.arena then
  if m.arena.units then detach(m.arena.units,u) end
  if m.arena.foes then detach(m.arena.foes,u) end
 end
 table.insert(m.belly,{u=u,at=X.now()+C.digest,a=a})
 h:EmitSound("Hero_Pudge.Swallow") X.pop("hookhit",nil,nil,h)
 X.log("SWALLOW",h,u,#m.belly)
 -- R7 §17.3.3 [У]: Devour NEVER interrupts Pudge's active pudge_dismember channel (opts reserved for callers).
end
function P.empty(m,reason)
 local h=m.h
 for i=#(m.belly or {}),1,-1 do
  local b=m.belly[i] local u=b.u
  if reason or not X.live(u) or X.now()>=b.at then
   table.remove(m.belly,i)
   if X.valid(u) then
    u.wcInside=nil u:RemoveModifierByName("modifier_wc_inside") u:RemoveNoDraw()
    if reason=="cleanup" then X.remove(u)
    elseif X.live(u) then
     FindClearSpaceForUnit(u,h:GetAbsOrigin()+Vector(80*i,50,0),true)
     if not reason then
      u:Kill(b.a,h)
      if not X.live(u) then
       local gainRaw=(m.digestStrFrac or 0)+C.str+sfStat(h,"pudge_16")
       local gain=math.floor(gainRaw+1e-6)
       m.digestStrFrac=math.max(0,gainRaw-gain)
       if gain>0 then
        m:SetStackCount(m:GetStackCount()+gain)
        h:CalculateStatBonus(true)
       end
       X.log("DIGEST",h,u,m:GetStackCount())
      end
     end
     if m.arena and m.arena.units then table.insert(m.arena.units,u) end
     if X.live(u) then
      if m.arena and m.arena.foes then table.insert(m.arena.foes,u) end
      X.log("SPIT",h,u,reason)
     end
    end
   end
  end
 end
end
local function cutCloudFx(c)
 if not c then return end
 if c.fx then
  X.cut(c.fx)
  c.fx=nil
 end
 if c.gasFx then
  X.cut(c.gasFx)
  c.gasFx=nil
 end
end
function P.cleanup(m,reason)
 if not m then return end
 stopPassiveRot(m)
 for i=#(m.gas or {}),1,-1 do
  cutCloudFx(m.gas[i])
  table.remove(m.gas,i)
 end
 if reason then P.empty(m,reason) end
 if reason=="cleanup" or reason=="switch" then
  local h=m.h
  if X.valid(h) and h.RemoveModifierByName then
   h:RemoveModifierByName("modifier_wc_pudge_innate")
  end
  m.innateBonusStr=0
 end
end
function P.tick(m)
 local h=m.h
 if not X.valid(h) then stopPassiveRot(m) return end
 if m.belly then P.empty(m,not h:IsAlive() and "death" or nil) end
 syncInnateStr(m)
 local a=h.FindAbilityByName and h:FindAbilityByName("pudge_rot")
 local passiveOn=a and a:GetLevel()>0 and h:IsAlive() and m.on and m.on[2]==1
 if not passiveOn then
  stopPassiveRot(m)
 end
 local t=X.now()
 -- Handle Rot toggle immediately (do not wait for 0.2s C.tick throttle, preventing native Rot self-damage/sound leak!)
 if passiveOn and a.GetToggleState and a:GetToggleState() then
  a:ToggleAbility()
  if h.StopSound then h:StopSound("Hero_Pudge.Rot") end
  local channeling=(h.IsChanneling and h:IsChanneling()) and true or false
  if not channeling and t>=(m.rotPushReadyAt or 0) then
   local p=h:GetAbsOrigin()
   m.rotPushReadyAt=t+P.CFG.rotPushCooldown
   if a.StartCooldown then a:StartCooldown(P.CFG.rotPushCooldown) end
   if h.EmitSound then h:EmitSound(P.ASSETS.gasPushSound) end
   m.gas=m.gas or {}
   local cloudDur=math.max(0.1,C.cloud+sfStat(h,"pudge_7"))
   local cloudR=math.max(P.CFG.rotCloudRadiusMin,C.radius*P.CFG.rotCloudRadiusMult)+sfStat(h,"pudge_5")
   local fx=X.particle("rot",p,cloudR)
   local gasFx=nil
   if ParticleManager and ParticleManager.CreateParticle then
    gasFx=ParticleManager:CreateParticle(P.ASSETS.gasCloudFx,PATTACH_WORLDORIGIN,nil)
    if ParticleManager.SetParticleControl then
     ParticleManager:SetParticleControl(gasFx,0,p)
     ParticleManager:SetParticleControl(gasFx,1,Vector(cloudR,cloudR,cloudR))
    end
    local burstFx=ParticleManager:CreateParticle(P.ASSETS.gasBurstFx,PATTACH_WORLDORIGIN,nil)
    if ParticleManager.SetParticleControl then
     ParticleManager:SetParticleControl(burstFx,0,p)
     ParticleManager:SetParticleControl(burstFx,1,Vector(cloudR,cloudR,cloudR))
    end
    if ParticleManager.ReleaseParticleIndex then
     ParticleManager:ReleaseParticleIndex(burstFx)
    end
   end
   local cloud={p=p,r=cloudR,at=t+cloudDur,epoch=X.epoch,fx=fx,gasFx=gasFx,level=a:GetLevel()}
   table.insert(m.gas,cloud)
   X.timer(h,cloudDur,function() end,function()
    cutCloudFx(cloud)
   end)
   -- Push Pudge forward via gas burst (skipped while channeling Dismember, rooted, or motion-controlled!)
   local rooted=(h.IsRooted and h:IsRooted()) or (h.IsCurrentlyHorizontalMotionControlled and h:IsCurrentlyHorizontalMotionControlled())
   local fwd=h:GetForwardVector() fwd.z=0
   if not rooted and fwd:Length2D()>0.1 then
    local dest=X.safe(h,p,p+fwd:Normalized()*P.CFG.rotPushDist)
    X.arc(h,a,h,dest,P.CFG.rotPushTime,P.CFG.rotPushHeight,function() end)
   end
   X.log("ROT_GAS_PUSH",h,nil,p)
  end
 end
 if t<(m.nextGas or -100) then return end
 m.nextGas=t+C.tick
 m.gas=m.gas or {}
 -- R7 §17.3.3: Rot Gift 2 — passive permanent aura around Pudge (damages/slows foes, no self-damage, reduces heal/regen)
 -- + active gas push forward (12-15s CD [П]) leaving ONE enlarged stationary cloud (C.cloud, slows allies without dmg).
 if passiveOn then
  local p=h:GetAbsOrigin()
  local auraR=math.max(P.CFG.rotAuraMinRadius,a:GetSpecialValueFor("rot_radius") or P.CFG.rotAuraMinRadius)+sfStat(h,"pudge_5")
  local rotDps=math.max(P.CFG.rotAuraMinDps,a:GetSpecialValueFor("rot_damage") or 60)+sfStat(h,"pudge_4")
  startPassiveRot(m,a,auraR)
  local rotSlowBonus=math.max(0,sfStat(h,"pudge_6"))
  for _,u in ipairs(X.all(h,p,auraR)) do
   if u.winterFoe and X.live(u) then
    X.hurt(h,a,u,rotDps*C.tick)
    u:AddNewModifier(h,a,"modifier_pudge_rot_slow",{duration=0.4})
    if rotSlowBonus>0 then
     u:AddNewModifier(h,a,"modifier_wc_rot_slow_bonus",{duration=0.4,slow_pct=rotSlowBonus})
    end
   end
  end
 end
 local seen={}
 local cloudSlow=math.max(0,math.min(95,C.slow+sfStat(h,"pudge_6")))
 local cloudDpsBonus=sfStat(h,"pudge_4")
 for i=#m.gas,1,-1 do
  local c=m.gas[i]
  if t>=c.at or c.epoch~=X.epoch then
   cutCloudFx(c)
   table.remove(m.gas,i)
  else
   for _,u in ipairs(X.all(h,c.p,c.r,true)) do
    if u~=h and (u.winterFoe or u:IsRealHero()) and (seen[u] or 0)<C.overlap then
     seen[u]=(seen[u] or 0)+1
     local friend=u:GetTeamNumber()==h:GetTeamNumber()
     u:AddNewModifier(h,a,"modifier_wc_gas",{duration=C.tick+.15,slow=friend and -C.slow/2 or -cloudSlow})
     if not friend then
      local rotLvl=(a and a:GetLevel()>0) and a:GetLevel() or c.level or 1
      local dps=(C.dps[math.min(#C.dps,math.max(1,rotLvl))] or 0)+cloudDpsBonus
      X.hurt(h,a,u,dps*C.tick)
     end
    end
   end
  end
 end
end
return P
